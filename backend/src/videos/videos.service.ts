import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Video } from './video.entity';
import * as fs from 'fs';
import * as path from 'path';

// Python analysis service URL
const ANALYSIS_API_URL = process.env.ANALYSIS_API_URL || 'http://localhost:8000';

@Injectable()
export class VideosService {
  private static readonly RECONCILE_INTERVAL_MS = 30_000;
  private static readonly RECONCILE_MAX_ATTEMPTS = 3;

  // Background completion watcher: polls analysis-api for every video that is
  // still queued/processing and persists the result the instant it sees
  // `completed` — independent of the Flutter client. This is what guarantees a
  // long job is never lost if the client stops polling (e.g. the user closes
  // the progress dialog or navigates away before the job finishes).
  private static readonly WATCH_INTERVAL_MS = 10_000;

  constructor(
    @InjectRepository(Video)
    private videosRepository: Repository<Video>,
  ) {
    setInterval(() => {
      this.reconcileAllStuckJobs().catch((err) => {
        console.error('[analysis-status] background reconciliation error:', err);
      });
    }, VideosService.RECONCILE_INTERVAL_MS);

    setInterval(() => {
      this.watchAnalysisJobs().catch((err) => {
        console.error('[analysis-status] background watch error:', err);
      });
    }, VideosService.WATCH_INTERVAL_MS);
  }

  // -----------------------------------------------------------------------
  // Retry / timeout helpers
  // -----------------------------------------------------------------------

  private static readonly unreachableCounts = new Map<number, number>();
  private static readonly MAX_UNREACHABLE_COUNT = 3;
  private static readonly RETRIES = 2;
  private static readonly BASE_RETRY_DELAY_MS = 500;

  private classifyFetchError(error: unknown): string {
    const err = error as { cause?: Error; message?: string };
    const msg = err.cause?.message || err.message || 'Network error';
    if (msg.includes('ECONNREFUSED')) return 'Connection refused';
    if (msg.includes('ECONNRESET')) return 'Connection reset';
    if (msg.includes('ETIMEDOUT') || msg.includes('ESOCKETTIMEDOUT')) return 'Connection timed out';
    if (msg.includes('ENOTFOUND') || msg.includes('EAI_AGAIN')) return 'DNS resolution failed';
    if (msg.includes('fetch failed')) return 'Fetch failed (network layer)';
    return msg;
  }

  private async fetchWithRetry(
    url: string,
    options: RequestInit = {},
    signal?: AbortSignal,
  ): Promise<Response> {
    const mergedSignal = signal ? AbortSignal.any([signal, AbortSignal.timeout(15_000)]) : AbortSignal.timeout(15_000);

    for (let attempt = 0; attempt <= VideosService.RETRIES; attempt++) {
      try {
        const response = await fetch(url, { ...options, signal: mergedSignal });
        if (!response.ok) {
          return response;
        }
        return response;
      } catch (error) {
        if (attempt === VideosService.RETRIES) {
          throw error;
        }
        const delay = VideosService.BASE_RETRY_DELAY_MS * 2 ** attempt;
        await new Promise(resolve => setTimeout(resolve, delay));
      }
    }
    throw new Error('fetchWithRetry: unreachable');
  }

  private incrementUnreachable(id: number): number {
    const current = VideosService.unreachableCounts.get(id) || 0;
    const next = current + 1;
    VideosService.unreachableCounts.set(id, next);
    return next;
  }

  private resetUnreachable(id: number): void {
    VideosService.unreachableCounts.delete(id);
  }

  // -----------------------------------------------------------------------
  // Video CRUD
  // -----------------------------------------------------------------------

  async uploadVideo(
    file: Express.Multer.File,
    userId: string,
    title: string,
    description?: string,
  ): Promise<Video> {
    const video = this.videosRepository.create({
      title,
      description,
      filename: file.filename,
      filepath: file.path,
      uploadedBy: userId,
      data: fs.readFileSync(file.path).toString('base64'),
      metadata: {
        size: file.size,
        format: file.mimetype,
      },
      processingStatus: 'completed',
      analysisStatus: 'none',
    });

    const newVideo = await this.videosRepository.save(video);

    const thumbPath = await this.generateThumbnail(newVideo.id, file.path);
    if (thumbPath) {
      await this.videosRepository.update(newVideo.id, {
        thumbnailUrl: `/videos/${newVideo.id}/thumbnail`,
      });
    }

    return newVideo;
  }

  async findAll(userId: string): Promise<Video[]> {
    const query = this.videosRepository.createQueryBuilder('video')
      .leftJoinAndSelect('video.uploader', 'uploader')
      .orderBy('video.uploadedAt', 'DESC');

    if (userId) {
      query.where('video.uploadedBy = :userId', { userId });
    }

    return query.getMany();
  }

  async findOne(id: number): Promise<Video> {
    return this.videosRepository.findOne({
      where: { id },
      relations: ['uploader'],
    });
  }

  async updateAnalysis(id: number, analysisData: any): Promise<Video> {
    await this.videosRepository.update(id, {
      analysisData: JSON.stringify(analysisData),
    });
    return this.findOne(id);
  }

  async delete(id: number): Promise<void> {
    const video = await this.findOne(id);
    if (video && video.filepath) {
      try {
        fs.unlinkSync(video.filepath);
      } catch (error) {
        console.error('Error deleting video file:', error);
      }
    }
    if (video && video.analyzedVideoFilename) {
      try {
        fs.unlinkSync(path.join(this.analyzedVideoDir, video.analyzedVideoFilename));
      } catch (error) {
        console.error('Error deleting analyzed video file:', error);
      }
    }
    if (video && video.analyzedVideoPath) {
      try {
        fs.unlinkSync(video.analyzedVideoPath);
      } catch (error) {
        console.error('Error deleting analyzed video file (legacy path):', error);
      }
    }
    const thumbPath = this.getThumbnailPath(id);
    if (fs.existsSync(thumbPath)) {
      try {
        fs.unlinkSync(thumbPath);
      } catch (error) {
        console.error('Error deleting thumbnail file:', error);
      }
    }
    await this.videosRepository.delete(id);
  }

  private get uploadDir(): string {
    return process.env.UPLOAD_DIR || './uploads/videos';
  }

  async getVideoWithData(id: number): Promise<Video | null> {
    return this.videosRepository
      .createQueryBuilder('video')
      .addSelect('video.data')
      .where('video.id = :id', { id })
      .getOne();
  }

  async ensureFileOnDisk(id: number): Promise<string | null> {
    const video = await this.findOne(id);
    if (!video) {
      return null;
    }

    if (video.filepath && fs.existsSync(video.filepath)) {
      return video.filepath;
    }

    const withData = await this.getVideoWithData(id);
    if (!withData || !withData.data) {
      return null;
    }

    const dir = this.uploadDir;
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
    const filename = withData.filename || `video-${id}.mp4`;
    const outPath = path.join(dir, filename);
    fs.writeFileSync(outPath, Buffer.from(withData.data, 'base64'));
    await this.videosRepository.update(id, { filepath: outPath });
    return outPath;
  }

  async getVideoPath(id: number): Promise<string | undefined> {
    return (await this.ensureFileOnDisk(id)) || undefined;
  }

  // -----------------------------------------------------------------------
  // Analysis integration with Python service
  // -----------------------------------------------------------------------

  async triggerAnalysis(id: number): Promise<{ jobId: string }> {
    const video = await this.findOne(id);
    if (!video) {
      throw new Error('Video not found');
    }

    const filePath = await this.ensureFileOnDisk(id);
    if (!filePath) {
      throw new Error('Video file/data not available for analysis');
    }
    const absoluteVideoPath = path.resolve(filePath);
    console.log(`🔬 Triggering analysis for video ${id}: ${absoluteVideoPath}`);

    await this.videosRepository.update(id, {
      analysisStatus: 'queued',
      analysisProgress: 0,
      analysisMessage: 'Queued for analysis...',
    });

    try {
      const response = await this.fetchWithRetry(`${ANALYSIS_API_URL}/analyze`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          video_path: absoluteVideoPath,
          video_id: id,
          use_stubs: false,
        }),
      });

      if (!response.ok) {
        const error = await response.text();
        console.error(`❌ Analysis service error: ${error}`);
        await this.videosRepository.update(id, {
          analysisStatus: 'failed',
          analysisMessage: `Analysis failed to start: ${error}`,
        });
        throw new Error(`Analysis service error: ${error}`);
      }

      const result = await response.json();
      const jobId = result.job_id;

      await this.videosRepository.update(id, {
        analysisJobId: jobId,
        analysisMessage: 'Analysis started',
      });

      this.resetUnreachable(id);
      console.log(`📋 Analysis job started: ${jobId}`);
      return { jobId };
    } catch (error) {
      this.incrementUnreachable(id);
      throw error;
    }
  }

  private static readonly ORPHAN_TIMEOUT_MS = 30 * 60 * 1000;

  async resetAnalysis(id: number): Promise<Video> {
    await this.videosRepository.update(id, {
      analysisStatus: 'none',
      analysisProgress: 0,
      analysisJobId: null,
      analysisMessage: 'Analysis reset — ready to retry',
    });
    VideosService.unreachableCounts.delete(id);
    return this.findOne(id);
  }

  /// Persist a terminal status (and result payload) from analysis-api into the
  /// video row. Called both by the on-demand status endpoint and the background
  /// watcher so a completed job is always captured, even if the client stopped
  /// polling. Returns true if the row was moved to a terminal state.
  private async persistTerminalStatus(
    id: number,
    statusData: { status: string; progress: number; message: string; result?: any },
  ): Promise<boolean> {
    const updateData: Partial<Video> = {
      analysisStatus: statusData.status,
      analysisProgress: statusData.progress,
      analysisMessage: statusData.message,
    };
    if (statusData.status === 'completed' && statusData.result) {
      updateData.analysisData = JSON.stringify(statusData.result);
      updateData.analyzedVideoFilename = statusData.result.outputVideo;
      updateData.analyzedVideoPath = statusData.result.outputVideoPath;
    }
    await this.videosRepository.update(id, updateData);
    this.resetUnreachable(id);
    return true;
  }

  async reconcileAnalysisStatus(id: number): Promise<boolean> {
    const video = await this.findOne(id);
    if (!video) return false;

    const stuck = video.analysisStatus === 'queued' || video.analysisStatus === 'processing';

    if (stuck && !video.analysisJobId) {
      await this.resetAnalysis(id);
      return true;
    }

    if (!stuck) return false;

    try {
      const response = await this.fetchWithRetry(`${ANALYSIS_API_URL}/status/${video.analysisJobId}`);
      if (!response.ok) {
        await this.resetAnalysis(id);
        this.resetUnreachable(id);
        return true;
      }

      const statusData = await response.json();
      if (statusData.status === 'completed' || statusData.status === 'failed') {
        return await this.persistTerminalStatus(id, statusData);
      }
      this.resetUnreachable(id);
      return false;
    } catch (error) {
      const fails = this.incrementUnreachable(id);
      console.error(
        `[analysis-status] video ${id} unreachable (${fails}/${VideosService.MAX_UNREACHABLE_COUNT}): ${this.classifyFetchError(error)}`,
      );
      if (fails >= VideosService.MAX_UNREACHABLE_COUNT) {
        await this.videosRepository.update(id, {
          analysisStatus: 'failed',
          analysisProgress: 0,
          analysisMessage: `Analysis service unreachable: ${this.classifyFetchError(error)} (${fails} consecutive failures)`,
        });
        VideosService.unreachableCounts.delete(id);
        return true;
      }
      return false;
    }
  }

  /// Background loop: for every video still queued/processing, ask analysis-api
  /// for its current status and persist the result the moment it completes.
  /// This makes result capture independent of any client polling.
  async watchAnalysisJobs(): Promise<void> {
    const active = await this.videosRepository.find({
      where: [
        { analysisStatus: 'queued' },
        { analysisStatus: 'processing' },
      ],
    });

    for (const video of active) {
      if (!video.analysisJobId) {
        await this.resetAnalysis(video.id);
        continue;
      }

      try {
        const response = await this.fetchWithRetry(`${ANALYSIS_API_URL}/status/${video.analysisJobId}`);
        if (!response.ok) {
          // Non-2xx from analysis-api: leave as-is; reconcile handles resets.
          continue;
        }

        const statusData = await response.json();

        // Persist progress/status so the on-demand endpoint reflects reality.
        const updateData: Partial<Video> = {
          analysisStatus: statusData.status,
          analysisProgress: statusData.progress,
          analysisMessage: statusData.message,
        };
        await this.videosRepository.update(video.id, updateData);
        this.resetUnreachable(video.id);

        if (statusData.status === 'completed' && statusData.result) {
          await this.persistTerminalStatus(video.id, statusData);
          console.log(`[analysis-status] video ${video.id} result persisted by watcher`);
        } else if (statusData.status === 'failed') {
          await this.persistTerminalStatus(video.id, statusData);
        }
      } catch (error) {
        // Count consecutive failures but never mark failed from the watcher:
        // a brief network blip must not lose a long-running job. Only the
        // on-demand endpoint escalates to a failed status after the safety
        // net of MAX_UNREACHABLE_COUNT.
        this.incrementUnreachable(video.id);
        console.error(
          `[analysis-status] watcher video ${video.id} unreachable (${VideosService.unreachableCounts.get(video.id) || 0}/${VideosService.MAX_UNREACHABLE_COUNT}): ${this.classifyFetchError(error)}`,
        );
      }
    }
  }

  async reconcileAllStuckJobs(): Promise<void> {
    const stuckVideos = await this.videosRepository.find({
      where: [
        { analysisStatus: 'queued' },
        { analysisStatus: 'processing' },
      ],
    });

    for (const video of stuckVideos) {
      if (!video.analysisJobId) {
        await this.resetAnalysis(video.id);
        continue;
      }

      try {
        const terminal = await this.reconcileAnalysisStatus(video.id);
        if (terminal) {
          console.log(`[analysis-status] video ${video.id} reconciled to terminal state`);
        }
      } catch (error) {
        console.error(`[analysis-status] video ${video.id} reconciliation error:`, error);
      }
    }
  }

  async getAnalysisStatus(id: number): Promise<{
    status: string;
    progress: number;
    message: string;
    result: any;
  }> {
    const video = await this.findOne(id);
    if (!video) {
      throw new Error('Video not found');
    }

    const stuck = video.analysisStatus === 'queued' || video.analysisStatus === 'processing';
    if (stuck && !video.analysisJobId) {
      await this.videosRepository.update(id, {
        analysisStatus: 'none',
        analysisProgress: 0,
        analysisMessage: 'Analysis reset — ready to retry',
      });
      return {
        status: 'none',
        progress: 0,
        message: 'Analysis reset — ready to retry',
        result: video.analysisData ? JSON.parse(video.analysisData) : null,
      };
    }

    if (!video.analysisJobId) {
      return {
        status: video.analysisStatus || 'none',
        progress: video.analysisProgress || 0,
        message: video.analysisMessage || 'No analysis started',
        result: video.analysisData ? JSON.parse(video.analysisData) : null,
      };
    }

    try {
      const response = await this.fetchWithRetry(
        `${ANALYSIS_API_URL}/status/${video.analysisJobId}`,
      );

      if (response.status === 404) {
        await this.resetAnalysis(id);
        return {
          status: 'none',
          progress: 0,
          message: 'Analysis reset — job no longer exists on the server',
          result: null,
        };
      }

      if (!response.ok) {
        return {
          status: video.analysisStatus || 'unknown',
          progress: video.analysisProgress || 0,
          message: 'Unable to reach analysis service',
          result: null,
        };
      }

      const statusData = await response.json();

      const updateData: Partial<Video> = {
        analysisStatus: statusData.status,
        analysisProgress: statusData.progress,
        analysisMessage: statusData.message,
      };

      if (statusData.status === 'completed' && statusData.result) {
        updateData.analysisData = JSON.stringify(statusData.result);
        updateData.analyzedVideoFilename = statusData.result.outputVideo;
        updateData.analyzedVideoPath = statusData.result.outputVideoPath;
      }

      await this.videosRepository.update(id, updateData);
      this.resetUnreachable(id);

      return {
        status: statusData.status,
        progress: statusData.progress,
        message: statusData.message,
        result: statusData.result,
      };
    } catch (error) {
      const fails = this.incrementUnreachable(id);
      const reason = this.classifyFetchError(error);
      console.error(
        `[analysis-status] video ${id} unreachable (${fails}/${VideosService.MAX_UNREACHABLE_COUNT}): ${reason}`,
      );

      if (stuck && fails >= VideosService.MAX_UNREACHABLE_COUNT) {
        await this.videosRepository.update(id, {
          analysisStatus: 'failed',
          analysisProgress: 0,
          analysisMessage: `Analysis service unreachable: ${reason} (${fails} consecutive failures)`,
        });
        VideosService.unreachableCounts.delete(id);
        return {
          status: 'failed',
          progress: 0,
          message: `Analysis service unreachable: ${reason} (${fails} consecutive failures)`,
          result: null,
        };
      }

      return {
        status: 'error',
        progress: 0,
        message: `Analysis service unreachable: ${reason}`,
        result: null,
      };
    }
  }

  private get analyzedVideoDir(): string {
    return path.join(path.dirname(this.uploadDir), 'analyzed');
  }

  private get thumbnailsDir(): string {
    return path.resolve(path.dirname(this.uploadDir), 'thumbnails');
  }

  getThumbnailPath(id: number): string {
    return path.resolve(this.thumbnailsDir, `video-${id}.jpg`);
  }

  async generateThumbnail(videoId: number, videoPath: string): Promise<string | null> {
    const thumbDir = this.thumbnailsDir;
    if (!fs.existsSync(thumbDir)) {
      fs.mkdirSync(thumbDir, { recursive: true });
    }

    const thumbPath = path.join(thumbDir, `video-${videoId}.jpg`);
    if (fs.existsSync(thumbPath)) {
      return thumbPath;
    }

    try {
      const { execSync } = require('child_process');
      execSync(
        `ffmpeg -y -i "${videoPath}" -ss 00:00:00 -vframes 1 "${thumbPath}"`,
        { stdio: ['pipe', 'pipe', 'pipe'] }
      );
      if (fs.existsSync(thumbPath)) {
        return thumbPath;
      }
    } catch (error) {
      console.error(`[thumbnail] failed to generate thumbnail for video ${videoId}:`, error);
    }
    return null;
  }

  async backfillMissingThumbnails(): Promise<{ processed: number; generated: number }> {
    const videos = await this.videosRepository
      .createQueryBuilder('video')
      .where('video."thumbnailUrl" IS NULL OR video."thumbnailUrl" = :empty', { empty: '' })
      .getMany();

    let generated = 0;
    for (const video of videos) {
      if (!video.filepath || !fs.existsSync(video.filepath)) {
        continue;
      }
      const thumbPath = await this.generateThumbnail(video.id, video.filepath);
      if (thumbPath) {
        await this.videosRepository.update(video.id, {
          thumbnailUrl: `/videos/${video.id}/thumbnail`,
        });
        generated++;
      }
    }
    return { processed: videos.length, generated };
  }

  async getAnalysisResult(id: number): Promise<any> {
    const video = await this.findOne(id);
    if (!video || video.analysisStatus !== 'completed' || !video.analysisData) {
      return null;
    }
    return JSON.parse(video.analysisData);
  }

  async getAnalyzedVideoPath(id: number): Promise<string | null> {
    const video = await this.findOne(id);
    if (!video || !video.analyzedVideoFilename) {
      return null;
    }

    const derived = path.join(this.analyzedVideoDir, video.analyzedVideoFilename);
    if (fs.existsSync(derived)) {
      return derived;
    }

    if (video.analyzedVideoPath && fs.existsSync(video.analyzedVideoPath)) {
      return video.analyzedVideoPath;
    }

    return null;
  }
}
