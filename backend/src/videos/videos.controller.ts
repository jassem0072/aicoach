import {
  Controller,
  Get,
  Post,
  Delete,
  Body,
  Param,
  UseGuards,
  Request,
  Req,
  Query,
  UseInterceptors,
  UploadedFile,
  Res,
  HttpException,
  HttpStatus,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { VideosService } from './videos.service';
import { CoachService } from '../coach/coach.service';
import { diskStorage } from 'multer';
import { extname } from 'path';
import { Response } from 'express';
import * as fs from 'fs';
import { JwtService } from '@nestjs/jwt';
import { ConfigService } from '@nestjs/config';

@Controller('videos')
export class VideosController {
  constructor(
    private readonly videosService: VideosService,
    private readonly coachService: CoachService,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
  ) {}

  @UseGuards(JwtAuthGuard)
  @Post('upload')
  @UseInterceptors(
    FileInterceptor('video', {
      storage: diskStorage({
        destination: process.env.UPLOAD_DIR || './uploads/videos',
        filename: (req, file, callback) => {
          const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1e9);
          const ext = extname(file.originalname);
          callback(null, `video-${uniqueSuffix}${ext}`);
        },
      }),
      fileFilter: (req, file, callback) => {
        const allowed = [
          'video/mp4', 'video/avi', 'video/x-msvideo',
          'video/quicktime', 'video/webm', 'video/x-matroska',
          'application/octet-stream',
        ];
        const ok = allowed.some((m) => file.mimetype === m || file.mimetype.startsWith('video/'));
        if (!ok) {
          return callback(
            new HttpException('Only video files are allowed!', HttpStatus.BAD_REQUEST),
            false,
          );
        }
        callback(null, true);
      },
      limits: {
        fileSize: 500 * 1024 * 1024, // 500MB max file size
      },
    }),
  )
  async uploadVideo(
    @UploadedFile() file: Express.Multer.File,
    @Request() req,
    @Body('title') title: string,
    @Body('description') description?: string,
  ) {
    if (!file) {
      throw new HttpException('No file uploaded', HttpStatus.BAD_REQUEST);
    }

    if (!title) {
      throw new HttpException('Title is required', HttpStatus.BAD_REQUEST);
    }

    const video = await this.videosService.uploadVideo(
      file,
      req.user.userId,
      title,
      description,
    );

    await this.coachService.invalidateCache(req.user.userId);

    return {
      message: 'Video uploaded successfully',
      video: {
        id: video.id,
        title: video.title,
        description: video.description,
        filename: video.filename,
        uploadedAt: video.uploadedAt,
        metadata: video.metadata,
      },
    };
  }

  @UseGuards(JwtAuthGuard)
  @Get()
  async getAllVideos(@Request() req) {
    const videos = await this.videosService.findAll(req.user.userId);
    const base = `${req.protocol}://${req.get('host')}`;
    
    return videos.map(video => ({
      id: video.id,
      title: video.title,
      description: video.description,
      filename: video.filename,
      thumbnailUrl: video.thumbnailUrl ? `${base}${video.thumbnailUrl}` : null,
      duration: video.duration,
      metadata: video.metadata,
      processingStatus: video.processingStatus,
      analysisStatus: video.analysisStatus,
      analysisProgress: video.analysisProgress,
      analysisMessage: video.analysisMessage,
      analysisData: video.analysisData,
      uploadedBy: video.uploader?.email,
      uploadedAt: video.uploadedAt,
    }));
  }

  @UseGuards(JwtAuthGuard)
  @Get('my-videos')
  async getMyVideos(@Request() req) {
    const videos = await this.videosService.findAll(req.user.userId);
    const base = `${req.protocol}://${req.get('host')}`;
    
    return videos.map(video => ({
      id: video.id,
      title: video.title,
      description: video.description,
      filename: video.filename,
      thumbnailUrl: video.thumbnailUrl ? `${base}${video.thumbnailUrl}` : null,
      duration: video.duration,
      metadata: video.metadata,
      processingStatus: video.processingStatus,
      analysisStatus: video.analysisStatus,
      analysisProgress: video.analysisProgress,
      analysisMessage: video.analysisMessage,
      analysisData: video.analysisData,
      uploadedAt: video.uploadedAt,
    }));
  }

  @UseGuards(JwtAuthGuard)
  @Get(':id')
  async getVideo(@Param('id') id: string, @Request() req) {
    const video = await this.videosService.findOne(+id);
    
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    const base = `${req.protocol}://${req.get('host')}`;

    return {
      id: video.id,
      title: video.title,
      description: video.description,
      filename: video.filename,
      thumbnailUrl: video.thumbnailUrl ? `${base}${video.thumbnailUrl}` : null,
      duration: video.duration,
      metadata: video.metadata,
      processingStatus: video.processingStatus,
      analysisData: video.analysisData ? JSON.parse(video.analysisData) : null,
      analysisStatus: video.analysisStatus,
      analysisProgress: video.analysisProgress,
      analysisMessage: video.analysisMessage,
      analyzedVideoFilename: video.analyzedVideoFilename,
      uploadedBy: video.uploader?.email,
      uploadedAt: video.uploadedAt,
    };
  }

  @Get(':id/stream')
  async streamVideo(
    @Param('id') id: string,
    @Req() req: any,
    @Query('token') tokenQuery?: string,
    @Res() res?: Response,
  ) {
    const token = this.extractToken(req, tokenQuery);
    if (!token) {
      throw new HttpException('Unauthorized', HttpStatus.UNAUTHORIZED);
    }

    const videoPath = await this.videosService.getVideoPath(+id);

    if (!videoPath || !fs.existsSync(videoPath)) {
      throw new HttpException('Video file not found', HttpStatus.NOT_FOUND);
    }

    this.streamFile(res, videoPath, (req.headers as Record<string, string | undefined>).range);
  }

  @Get(':id/thumbnail')
  async getThumbnail(@Param('id') id: string, @Res() res: Response) {
    const video = await this.videosService.findOne(+id);
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    const thumbPath = this.videosService.getThumbnailPath(+id);

    if (!fs.existsSync(thumbPath)) {
      throw new HttpException('Thumbnail not found', HttpStatus.NOT_FOUND);
    }

    res.sendFile(thumbPath);
  }

  @UseGuards(JwtAuthGuard)
  @Delete(':id')
  async deleteVideo(@Param('id') id: string, @Request() req) {
    const video = await this.videosService.findOne(+id);
    
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    // Only allow deletion by uploader or admin
    if (video.uploadedBy !== req.user.userId) {
      throw new HttpException('Unauthorized to delete this video', HttpStatus.FORBIDDEN);
    }

    await this.videosService.delete(+id);
    return { message: 'Video deleted successfully' };
  }

  // -----------------------------------------------------------------------
  // Analysis endpoints
  // -----------------------------------------------------------------------

  /**
   * Trigger AI video analysis using the Python football_analysis pipeline.
   * This starts an asynchronous analysis job.
   */
  @UseGuards(JwtAuthGuard)
  @Post(':id/analyze')
  async analyzeVideo(@Param('id') id: string, @Request() req) {
    const video = await this.videosService.findOne(+id);
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    // Prevent duplicate/concurrent analysis jobs (would double GPU/CPU load
    // and previously caused an OOM). Reject a new trigger while one is still
    // queued or running.
    if (video.analysisStatus === 'queued' || video.analysisStatus === 'processing') {
      // Reconcile against the Python service: if the linked job has already
      // finished (or vanished), sync the stale row instead of 409-looping
      // forever. If it really is still running, keep rejecting.
      const terminal = await this.videosService.reconcileAnalysisStatus(+id);
      if (!terminal) {
        throw new HttpException(
          'Analysis already in progress for this video',
          HttpStatus.CONFLICT,
        );
      }
    }

    try {
      const { jobId } = await this.videosService.triggerAnalysis(+id);
      await this.coachService.invalidateCache(req.user.userId);
      return {
        message: 'Analysis started',
        jobId,
        videoId: video.id,
      };
    } catch (error) {
      console.error(`Analysis trigger failed: ${error.message}`);
      throw new HttpException(
        `Failed to start analysis: ${error.message}`,
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }
  }

  /**
   * Get the current status of an analysis job for a video.
   */
  @UseGuards(JwtAuthGuard)
  @Get(':id/analysis-status')
  async getAnalysisStatus(@Param('id') id: string) {
    const video = await this.videosService.findOne(+id);
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    const status = await this.videosService.getAnalysisStatus(+id);
    return {
      videoId: +id,
      ...status,
    };
  }

  /**
   * Return cached analysis results for a video without triggering a new job.
   * Always returns 200 so the client can use this as a cheap cache-aside
   * check without noisy 404s for videos that simply haven't been analyzed
   * yet.
   */
  @UseGuards(JwtAuthGuard)
  @Get(':id/analysis')
  async getAnalysis(@Param('id') id: string) {
    const video = await this.videosService.findOne(+id);
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }

    const result = await this.videosService.getAnalysisResult(+id);
    if (!result) {
      return {
        videoId: +id,
        cached: false,
        analysisStatus: video.analysisStatus,
      };
    }

    return {
      videoId: +id,
      cached: true,
      analysisStatus: video.analysisStatus,
      ...result,
    };
  }

  /**
   * Stream the analyzed (annotated) video.
   */
  @Get(':id/analyzed-stream')
  async streamAnalyzedVideo(
    @Param('id') id: string,
    @Req() req: any,
    @Query('token') tokenQuery?: string,
    @Res() res?: Response,
  ) {
    const token = this.extractToken(req, tokenQuery);
    if (!token) {
      throw new HttpException('Unauthorized', HttpStatus.UNAUTHORIZED);
    }

    const analyzedPath = await this.videosService.getAnalyzedVideoPath(+id);

    if (!analyzedPath) {
      throw new HttpException(
        'Analyzed video not available. Run analysis first.',
        HttpStatus.NOT_FOUND,
      );
    }

    this.streamFile(res, analyzedPath, (req.headers as Record<string, string | undefined>).range);
  }

  /**
   * Save analysis data manually (legacy endpoint for mock analysis).
   */
  /**
   * Force-reset a stuck analysis status (e.g. left permanently `queued` after
   * a crash) so the user can retry. Returns the updated video.
   */
  @UseGuards(JwtAuthGuard)
  @Post(':id/reset-analysis')
  async resetAnalysis(@Param('id') id: string) {
    const video = await this.videosService.findOne(+id);
    if (!video) {
      throw new HttpException('Video not found', HttpStatus.NOT_FOUND);
    }
    const updated = await this.videosService.resetAnalysis(+id);
    return {
      message: 'Analysis status reset',
      video: {
        id: updated.id,
        analysisStatus: updated.analysisStatus,
        analysisProgress: updated.analysisProgress,
        analysisMessage: updated.analysisMessage,
      },
    };
  }

  @UseGuards(JwtAuthGuard)
  @Post('backfill-thumbnails')
  async backfillThumbnails(@Request() req) {
    const result = await this.videosService.backfillMissingThumbnails();
    return {
      message: 'Backfill complete',
      ...result,
    };
  }

  @UseGuards(JwtAuthGuard)
  @Post(':id/save-analysis')
  async saveAnalysis(@Param('id') id: string, @Body() analysisData: any) {
    const video = await this.videosService.updateAnalysis(+id, analysisData);
    
    return {
      message: 'Analysis data updated',
      video: {
        id: video.id,
        analysisData: JSON.parse(video.analysisData || '{}'),
      },
    };
  }

  // -----------------------------------------------------------------------
  // Helpers
  // -----------------------------------------------------------------------

  /**
   * Resolve the JWT from either the Authorization header or a `?token=`
   * query param. Browser <video> elements cannot set request headers, so the
   * stream endpoints also accept the token as a query parameter. Returns null
   * when no valid token is present.
   */
  private extractToken(req: any, tokenQuery?: string): string | null {
    const header = (req.headers as Record<string, string | undefined>).authorization;
    let token: string | undefined = tokenQuery;
    if (!token && header) {
      token = header.startsWith('Bearer ') ? header.substring(7) : header;
    }
    if (!token) return null;
    try {
      this.jwtService.verify(token, {
        secret: this.configService.get<string>('JWT_SECRET'),
      });
      return token;
    } catch {
      return null;
    }
  }

  /**
   * Stream a video file to the client with proper HTTP Range support and a
   * correct Content-Type. Range support is required for HTML5 <video> playback
   * (seeking + buffering) in modern browsers.
   */
  private streamFile(res: Response, filePath: string, range?: string): void {
    const stat = fs.statSync(filePath);
    const fileSize = stat.size;
    const contentType = this.getContentType(filePath);

    if (range) {
      const parts = range.replace(/bytes=/, '').split('-');
      const start = parseInt(parts[0], 10);
      const end = parts[1] ? parseInt(parts[1], 10) : fileSize - 1;

      if (isNaN(start) || start >= fileSize) {
        res.writeHead(416, { 'Content-Range': `bytes */${fileSize}` });
        res.end();
        return;
      }

      const safeEnd = Math.min(end, fileSize - 1);
      const chunkSize = safeEnd - start + 1;

      res.writeHead(206, {
        'Content-Range': `bytes ${start}-${safeEnd}/${fileSize}`,
        'Accept-Ranges': 'bytes',
        'Content-Length': chunkSize,
        'Content-Type': contentType,
      });

      fs.createReadStream(filePath, { start, end: safeEnd }).pipe(res);
      return;
    }

    res.writeHead(200, {
      'Content-Length': fileSize,
      'Accept-Ranges': 'bytes',
      'Content-Type': contentType,
    });

    fs.createReadStream(filePath).pipe(res);
  }

  private getContentType(filePath: string): string {
    switch (extname(filePath).toLowerCase()) {
      case '.mp4':
      case '.m4v':
        return 'video/mp4';
      case '.webm':
        return 'video/webm';
      case '.ogg':
        return 'video/ogg';
      case '.mov':
        return 'video/quicktime';
      case '.avi':
        return 'video/x-msvideo';
      case '.mkv':
        return 'video/x-matroska';
      default:
        return 'application/octet-stream';
    }
  }
}
