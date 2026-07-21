import { Injectable, NotFoundException, InternalServerErrorException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Video } from '../videos/video.entity';
import { GoogleGenerativeAI, GenerativeModel, Schema, SchemaType } from '@google/generative-ai';

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

export interface TacticalSummary {
  formation: string;
  style: 'Attacking' | 'Defensive' | 'Balanced' | 'Counter-Attacking';
  attackRating: number;
  possessionRating: number;
  pressingRating: number;
  summary: string;
}

export interface DrillRecommendation {
  title: string;
  description: string;
  icon: string;
  duration: string;
  difficulty: 'LOW' | 'MEDIUM' | 'HIGH';
}

export interface RoleExercise {
  role: string;
  exercise: {
    title: string;
    focus: string;
    description: string;
    duration: string;
    difficulty: 'LOW' | 'MEDIUM' | 'HIGH';
  };
}

export interface TrainingSlot {
  day: string;
  session: string;
  time: string;
  isActive: boolean;
}

export interface PlayerActivityEntry {
  playerId: number;
  team: number;
  ballTouches: number;
  framesTracked: number;
  timeOnPitch: number;
  distanceM: number;
  speedAvg: number;
  speedMax: number;
  avgZone: string;
  activityLabel: string;
  intensityLabel: string;
  role: string;
}

export interface CoachInsights {
  hasData: boolean;
  message?: string;
  tacticalSummary?: TacticalSummary;
  drillRecommendations?: DrillRecommendation[];
  trainingSchedule?: TrainingSlot[];
  playerActivity?: PlayerActivityEntry[];
  roleExercises?: RoleExercise[];
  formationPositions?: Record<number, { x: number; y: number }>;
  team1FormationPositions?: Record<number, { x: number; y: number }>;
  team2FormationPositions?: Record<number, { x: number; y: number }>;
  playerStats?: Array<{
    playerId: number;
    team: number;
    role: string;
    ballTouches: number;
    timeOnPitch: number;
    avgZone: string;
  }>;
  cachedAt?: string;
  aiError?: string;
}

interface CacheEntry {
  data: CoachInsights;
  expiresAt: number;
}

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

@Injectable()
export class CoachService {
  private readonly gemini: GenerativeModel | null = null;
  private readonly cache = new Map<string, CacheEntry>();

  private static readonly FORMATION_ROLE_SLOTS: Record<string, string[]> = {
    '4-3-3': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'RM', 'LW', 'ST', 'RW'],
    '4-4-2': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'ST', 'ST'],
    '3-5-2': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'LM', 'RM', 'ST', 'ST'],
    '4-2-3-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CDM', 'CDM', 'LM', 'CAM', 'RM', 'ST'],
    '4-5-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'LW', 'ST'],
    '5-3-2': ['GK', 'LWB', 'LCB', 'CB', 'RCB', 'RWB', 'CM', 'CM', 'CM', 'ST', 'ST'],
    '4-1-4-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CDM', 'LM', 'CM', 'CM', 'RM', 'ST'],
    '4-4-1-1': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'LM', 'CM', 'CM', 'RM', 'CAM', 'ST'],
    '3-4-3': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'LW', 'ST', 'RW'],
    '5-4-1': ['GK', 'LWB', 'LCB', 'CB', 'RCB', 'RWB', 'LM', 'CM', 'CM', 'RM', 'ST'],
    '3-4-1-2': ['GK', 'LCB', 'CB', 'RCB', 'LWB', 'CM', 'CM', 'RWB', 'CAM', 'ST', 'ST'],
    '4-3-1-2': ['GK', 'LB', 'LCB', 'RCB', 'RB', 'CM', 'CM', 'CM', 'CAM', 'ST', 'ST'],
  };

  get formationRoleSlots(): Record<string, string[]> {
    return CoachService.FORMATION_ROLE_SLOTS;
  }

  constructor(
    @InjectRepository(Video)
    private readonly videosRepository: Repository<Video>,
    private readonly configService: ConfigService,
  ) {
    const apiKey = this.configService.get<string>('GEMINI_API_KEY');
    if (apiKey && apiKey !== 'your-gemini-api-key-here') {
      const genAI = new GoogleGenerativeAI(apiKey);
      this.gemini = genAI.getGenerativeModel({ model: 'gemini-flash-latest' });
    }
  }

  // -------------------------------------------------------------------------
  // Public API
  // -------------------------------------------------------------------------

  async getInsights(userId: string): Promise<CoachInsights> {
    console.log('[INSIGHTS] getInsights called for', userId, 'gemini?', !!this.gemini);
    const video = await this.findLatestAnalyzedVideo(userId);
    console.log('[INSIGHTS] video=', video ? video.id + '/' + video.analysisStatus : 'null', 'hasAnalysisData?', !!video?.analysisData);
    if (!video || !video.analysisData) {
      return {
        hasData: false,
        message: 'Upload and analyze a match video to unlock AI coaching insights.',
      };
    }

    const analyzedAt = video.uploadedAt instanceof Date
      ? video.uploadedAt.toISOString()
      : new Date().toISOString();

    const cacheKey = `${userId}:${analyzedAt}`;
    const cached = this.getCached(cacheKey);
    if (cached) {
      return cached;
    }

    let analysisData: Record<string, any>;
    try {
      analysisData = JSON.parse(video.analysisData);
    } catch {
      return {
        hasData: false,
        message: 'Analysis data is corrupted. Please re-analyze this video.',
      };
    }

    const realStats = this.computeRealStats(analysisData);
    const playerActivity = realStats.playerActivity;

    let tacticalSummary: TacticalSummary | undefined;
    let drillRecommendations: DrillRecommendation[] | undefined;
    let trainingSchedule: TrainingSlot[] | undefined;
    let roleExercises: RoleExercise[] | undefined;
    let aiError: string | undefined;

    if (this.gemini) {
      try {
        const aiResult = await this.callGemini(realStats, playerActivity);
        tacticalSummary = aiResult.tacticalSummary;
        drillRecommendations = aiResult.drillRecommendations;
        trainingSchedule = aiResult.trainingSchedule;
        roleExercises = aiResult.roleExercises;
      } catch (err: any) {
        console.error('Gemini call failed, falling back to real stats only', err);
        aiError = err?.message ?? 'AI generation failed';
      }
    } else {
      aiError = 'AI coach is not configured (missing API key)';
    }

    if (!tacticalSummary) {
      tacticalSummary = this.buildFallbackTacticalSummary(realStats);
    }

    if (!drillRecommendations || drillRecommendations.length === 0) {
      drillRecommendations = this.buildFallbackDrillRecommendations(realStats, tacticalSummary);
    }

    if (!roleExercises || roleExercises.length === 0) {
      roleExercises = this.buildFallbackRoleExercises(realStats, tacticalSummary);
    }

    if (!trainingSchedule || trainingSchedule.length === 0) {
      trainingSchedule = this.buildFallbackTrainingSchedule(tacticalSummary, drillRecommendations);
    }

    const insights: CoachInsights = {
      hasData: true,
      tacticalSummary,
      drillRecommendations: drillRecommendations ?? [],
      trainingSchedule: trainingSchedule ?? [],
      playerActivity,
      roleExercises: roleExercises ?? [],
      formationPositions: realStats.formationPositions,
      team1FormationPositions: realStats.team1FormationPositions,
      team2FormationPositions: realStats.team2FormationPositions,
      playerStats: realStats.playerStatsSummary,
      cachedAt: analyzedAt,
      aiError,
    };

    this.setCache(cacheKey, insights);
    return insights;
  }

  async invalidateCache(userId: string): Promise<void> {
    for (const key of this.cache.keys()) {
      if (key.startsWith(`${userId}:`)) {
        this.cache.delete(key);
      }
    }
  }

  private dailyTipCache: { date: string; tip: string } | null = null;

  async getCoachingTip(): Promise<{ tip: string; date: string }> {
    const today = new Date().toISOString().split('T')[0];

    if (this.dailyTipCache && this.dailyTipCache.date === today) {
      return { tip: this.dailyTipCache.tip, date: today };
    }

    if (!this.gemini) {
      const fallback = 'Focus on building team cohesion through regular practice matches. Players who understand each other\'s movements perform better as a unit.';
      this.dailyTipCache = { date: today, tip: fallback };
      return { tip: fallback, date: today };
    }

    const topics = [
      'formation adaptation',
      'player physicality',
      'team chemistry',
      'defensive organization',
      'attacking patterns',
      'transition play',
      'set pieces',
      'youth development',
    ];

    const topic = topics[Math.floor(Math.random() * topics.length)];

    const prompt = `You are a football coaching advisor. Give one concise, practical coaching tip (2-3 sentences) about ${topic}. Focus on actionable advice that a coach can implement. Keep it simple and direct.`;

    try {
      const response = await this.gemini.generateContent({
        contents: [{ role: 'user', parts: [{ text: prompt }] }],
        generationConfig: {
          maxOutputTokens: 150,
        },
      });

      const text = response.response.text();
      if (!text) {
        throw new Error('Empty Gemini response');
      }

      const tip = text.trim();
      this.dailyTipCache = { date: today, tip };
      return { tip, date: today };
    } catch (err: any) {
      console.error('Gemini coaching tip failed:', err);
      const fallback = 'Focus on building team cohesion through regular practice matches. Players who understand each other\'s movements perform better as a unit.';
      this.dailyTipCache = { date: today, tip: fallback };
      return { tip: fallback, date: today };
    }
  }

  // -------------------------------------------------------------------------
  // Real data aggregation
  // -------------------------------------------------------------------------

  private computeRealStats(data: Record<string, any>): Record<string, any> {
    const ballControl = data.ballControl ?? {};
    const possessionByZone = data.possessionByZone ?? {};
    const formations = data.formations ?? {};

    // The Python analysis service keys teams by "1"/"2" (string) in
    // formations/possessionByZone. Accept both "1"/"2" and "team1"/"team2"
    // spellings so extraction works regardless of which the payload uses.
    const team1FormationRaw = formations['1'] ?? formations.team1 ?? [];
    const team2FormationRaw = formations['2'] ?? formations.team2 ?? [];
    const t1Zones = possessionByZone['1'] ?? possessionByZone.team1 ?? {};
    const t2Zones = possessionByZone['2'] ?? possessionByZone.team2 ?? {};

    const team1Formation = Array.isArray(team1FormationRaw) ? team1FormationRaw : [];
    const team2Formation = Array.isArray(team2FormationRaw) ? team2FormationRaw : [];

    // Player per-player stats. Prefer the detailed playerStats array when it
    // has entries; otherwise fall back to the per-team player id lists the
    // analysis service also emits (team1Players/team2Players).
    const playerStats = Array.isArray(data.playerStats) ? data.playerStats : [];
    const team1IdsFromList: number[] = Array.isArray(data.team1Players)
      ? data.team1Players.map((p: any) => Number(p.id ?? p))
      : [];
    const team2IdsFromList: number[] = Array.isArray(data.team2Players)
      ? data.team2Players.map((p: any) => Number(p.id ?? p))
      : [];

    const team1Stats = playerStats
      .filter((p: any) => p.team === 1 || p.team === '1')
      .sort((a: any, b: any) => (b.framesTracked ?? 0) - (a.framesTracked ?? 0));
    const team2Stats = playerStats
      .filter((p: any) => p.team === 2 || p.team === '2')
      .sort((a: any, b: any) => (b.framesTracked ?? 0) - (a.framesTracked ?? 0));

    const team1TopIds = new Set([
      ...team1Stats.slice(0, 14).map((p: any) => p.playerId),
      ...team1IdsFromList.slice(0, 14),
    ]);
    const team2TopIds = new Set([
      ...team2Stats.slice(0, 14).map((p: any) => p.playerId),
      ...team2IdsFromList.slice(0, 14),
    ]);

    const team1Possession = Number(ballControl.team1 ?? ballControl['1'] ?? 0);
    const team2Possession = Number(ballControl.team2 ?? ballControl['2'] ?? 0);

    const formationPositions: Record<number, { x: number; y: number }> = {};
    const team1FormationPositions: Record<number, { x: number; y: number }> = {};
    const team2FormationPositions: Record<number, { x: number; y: number }> = {};
    const addFormation = (raw: any[], ids: Set<number>, target: Record<number, { x: number; y: number }>) => {
      for (const p of raw) {
        if (!p) continue;
        const pid = Number(p.playerId ?? p.id);
        if (ids.has(pid) || ids.size === 0) {
          target[pid] = { x: Number(p.x), y: Number(p.y) };
          formationPositions[pid] = { x: Number(p.x), y: Number(p.y) };
        }
      }
    };
    addFormation(team1Formation, team1TopIds, team1FormationPositions);
    addFormation(team2Formation, team2TopIds, team2FormationPositions);

    // If no detailed player stats exist, synthesize minimal activity entries
    // from the formation positions so the coach screen still shows real players
    // rather than an empty list for an analyzed video.
    const playerActivity: PlayerActivityEntry[] = team1Stats.map((p: any) => ({
      playerId: p.playerId,
      team: 1,
      ballTouches: p.ballTouches ?? 0,
      framesTracked: p.framesTracked ?? 0,
      timeOnPitch: p.timeOnPitch ?? 0,
      distanceM: p.distanceM ?? 0,
      speedAvg: p.speedAvg ?? 0,
      speedMax: p.speedMax ?? 0,
      avgZone: p.avgZone ?? 'Unknown',
      activityLabel: 'Unknown',
      intensityLabel: 'Unknown',
      role: 'Unknown',
    }));
    if (playerActivity.length === 0) {
      for (const pid of team1TopIds) {
        if (formationPositions[pid]) {
          playerActivity.push({
            playerId: pid,
            team: 1,
            ballTouches: 0,
            framesTracked: 0,
            timeOnPitch: 0,
            distanceM: 0,
            speedAvg: 0,
            speedMax: 0,
            avgZone: 'Unknown',
            activityLabel: 'Unknown',
            intensityLabel: 'Unknown',
            role: 'Unknown',
          });
        }
      }
    }

    const roles = this.deriveRoles(formationPositions);

    // Sort by ballTouches: the analysis payload has no timeOnPitch/frames
    // signal that varies per player, so ballTouches is the only meaningful
    // engagement metric to rank top players for the prompt.
    const playerStatsSummary = playerActivity
      .sort((a, b) => (b.ballTouches ?? 0) - (a.ballTouches ?? 0))
      .slice(0, 14)
      .map((p) => ({
        playerId: p.playerId,
        role: roles[p.playerId] ?? 'Unknown',
        ballTouches: p.ballTouches ?? 0,
        timeOnPitch: p.timeOnPitch ?? 0,
        avgZone: p.avgZone ?? 'Unknown',
      }));

    return {
      playerActivity,
      team1Possession,
      team2Possession,
      t1Defensive: Number(t1Zones.defensive ?? 0),
      t1Middle: Number(t1Zones.middle ?? 0),
      t1Attacking: Number(t1Zones.attacking ?? 0),
      t2Defensive: Number(t2Zones.defensive ?? 0),
      t2Middle: Number(t2Zones.middle ?? 0),
      t2Attacking: Number(t2Zones.attacking ?? 0),
      totalPlayers: Number(data.totalPlayers ?? team1TopIds.size + team2TopIds.size),
      peakPlayersOnScreen: Number(data.peakPlayersOnScreen ?? 0),
      durationSeconds: Number(data.durationSeconds ?? 0),
      formationPositions,
      team1FormationPositions,
      team2FormationPositions,
      roles,
      playerStatsSummary,
    };
  }

  private deriveRoles(
    formationPositions: Record<number, { x: number; y: number }>,
  ): Record<number, string> {
    const entries = Object.entries(formationPositions).map(([id, pos]) => ({
      playerId: Number(id),
      x: pos.x,
      y: pos.y,
    }));

    if (entries.length === 0) {
      return {};
    }

    // Pitch coordinate space from analysis_api.py:
    //   x = pitch length [0, 23.32]  -> defensive (0) to attacking (23.32)
    //   y = pitch width  [0, 68]     -> left touchline (0) to right touchline (68)
    //
    // Use x for line splitting (defense/midfield/attack) and y for
    // left/center/right within each line.

    entries.sort((a, b) => a.x - b.x);

    const gaps: { index: number; gap: number }[] = [];
    for (let i = 1; i < entries.length; i++) {
      gaps.push({ index: i, gap: entries[i].x - entries[i - 1].x });
    }

    gaps.sort((a, b) => b.gap - a.gap);

    const lineBreaks = new Set<number>();
    if (gaps.length >= 2 && entries.length >= 6) {
      lineBreaks.add(gaps[0].index);
      lineBreaks.add(gaps[1].index);
    } else if (gaps.length >= 1 && entries.length >= 4) {
      lineBreaks.add(gaps[0].index);
    }

    const lines: typeof entries[] = [];
    let currentLine: typeof entries = [];
    for (let i = 0; i < entries.length; i++) {
      if (lineBreaks.has(i) && currentLine.length > 0) {
        lines.push(currentLine);
        currentLine = [];
      }
      currentLine.push(entries[i]);
    }
    if (currentLine.length > 0) {
      lines.push(currentLine);
    }

    if (lines.length !== 3 && entries.length >= 6) {
      const target = Math.ceil(entries.length / 3);
      lines.length = 0;
      currentLine = [];
      for (let i = 0; i < entries.length; i++) {
        currentLine.push(entries[i]);
        if (currentLine.length >= target && lines.length < 2) {
          lines.push(currentLine);
          currentLine = [];
        }
      }
      if (currentLine.length > 0) {
        lines.push(currentLine);
      }
    }

    const roles: Record<number, string> = {};

    for (const line of lines) {
      line.sort((a, b) => a.y - b.y);

      const count = line.length;
      const ids = line.map((p) => p.playerId);
      const avgX = count > 0 ? line.reduce((s, p) => s + p.x, 0) / count : 0;

      if (count === 1) {
        roles[ids[0]] = 'ST';
      } else if (count === 2) {
        if (avgX < 25) {
          roles[ids[0]] = 'LCB';
          roles[ids[1]] = 'RCB';
        } else if (avgX > 45) {
          roles[ids[0]] = 'LF';
          roles[ids[1]] = 'RF';
        } else {
          roles[ids[0]] = 'LCM';
          roles[ids[1]] = 'RCM';
        }
      } else if (count === 3) {
        if (avgX < 25) {
          roles[ids[0]] = 'LCB';
          roles[ids[1]] = 'CB';
          roles[ids[2]] = 'RCB';
        } else if (avgX > 45) {
          roles[ids[0]] = 'LW';
          roles[ids[1]] = 'ST';
          roles[ids[2]] = 'RW';
        } else {
          roles[ids[0]] = 'LM';
          roles[ids[1]] = 'CM';
          roles[ids[2]] = 'RM';
        }
      } else if (count === 4) {
        if (avgX < 25) {
          roles[ids[0]] = 'LB';
          roles[ids[1]] = 'LCB';
          roles[ids[2]] = 'RCB';
          roles[ids[3]] = 'RB';
        } else if (avgX > 45) {
          roles[ids[0]] = 'LM';
          roles[ids[1]] = 'LCM';
          roles[ids[2]] = 'RCM';
          roles[ids[3]] = 'RM';
        } else {
          roles[ids[0]] = 'LWM';
          roles[ids[1]] = 'LCM';
          roles[ids[2]] = 'RCM';
          roles[ids[3]] = 'RWM';
        }
      } else if (count === 5) {
        if (avgX < 25) {
          roles[ids[0]] = 'LWB';
          roles[ids[1]] = 'LCB';
          roles[ids[2]] = 'CB';
          roles[ids[3]] = 'RCB';
          roles[ids[4]] = 'RWB';
        } else {
          roles[ids[0]] = 'LWM';
          roles[ids[1]] = 'LCM';
          roles[ids[2]] = 'CM';
          roles[ids[3]] = 'RCM';
          roles[ids[4]] = 'RWM';
        }
      } else {
        for (let i = 0; i < ids.length; i++) {
          const side = i === 0 ? 'L' : i === ids.length - 1 ? 'R' : 'C';
          roles[ids[i]] = `${side}${count > 3 ? 'M' : 'P'}`;
        }
      }
    }

    return roles;
  }

  // -------------------------------------------------------------------------
  // Gemini
  // -------------------------------------------------------------------------

  private async callGemini(
    realStats: Record<string, any>,
    playerActivity: PlayerActivityEntry[],
  ): Promise<{
    tacticalSummary: TacticalSummary;
    drillRecommendations: DrillRecommendation[];
    trainingSchedule: TrainingSlot[];
    roleExercises: RoleExercise[];
  }> {
    if (!this.gemini) {
      throw new Error('Gemini model not initialized');
    }

    const prompt = this.buildPrompt(realStats, playerActivity);

    const response = await this.gemini.generateContent({
      contents: [{ role: 'user', parts: [{ text: prompt }] }],
      generationConfig: {
        responseMimeType: 'application/json',
        responseSchema: this.buildResponseSchema(),
      },
    });

    const text = response.response.text();
    if (!text) {
      throw new Error('Empty Gemini response');
    }

    console.log('[GEMINI-RAW]', text.slice(0, 2000));

    const parsed = JSON.parse(text) as {
      tacticalSummary: TacticalSummary;
      drillRecommendations: DrillRecommendation[];
      trainingSchedule: TrainingSlot[];
      roleExercises: RoleExercise[];
    };

    if (!parsed.drillRecommendations || parsed.drillRecommendations.length === 0) {
      console.log('[GEMINI-DEBUG] drillRecommendations empty/missing. keys=', Object.keys(parsed));
    }
    if (!parsed.roleExercises || parsed.roleExercises.length === 0) {
      console.log('[GEMINI-DEBUG] roleExercises empty/missing. roleExercises=', JSON.stringify(parsed.roleExercises));
    }

    return parsed;
  }

  private buildPrompt(realStats: Record<string, any>, playerActivity: PlayerActivityEntry[]): string {
    const topPlayers = playerActivity.slice(0, 14).map(p => `Player ${p.playerId} (${p.role}): ${p.ballTouches} touches, ${p.distanceM}m distance covered, avg speed ${p.speedAvg} km/h (max ${p.speedMax} km/h), zone: ${p.avgZone}, involvement: ${p.intensityLabel}`).join('\n');

    return `You are a football coaching AI. Analyze the following match data and return structured coaching insights.

MATCH DATA:
- Team 1 Ball Control: ${realStats.team1Possession}%
- Team 2 Ball Control: ${realStats.team2Possession}%
- Team 1 Possession by Zone: Defensive ${realStats.t1Defensive}%, Middle ${realStats.t1Middle}%, Attacking ${realStats.t1Attacking}%
- Team 2 Possession by Zone: Defensive ${realStats.t2Defensive}%, Middle ${realStats.t2Middle}%, Attacking ${realStats.t2Attacking}%
- Match Duration: ${realStats.durationSeconds}s
- Peak Players on Screen: ${realStats.peakPlayersOnScreen}

Top Player Activity (Team 1):
${topPlayers || 'No player data available'}

INSTRUCTIONS:
1. Formation: Identify the most likely formation (e.g., "4-3-3", "4-4-2", "3-5-2") from the average player positions provided.
2. Style: Classify as Attacking, Defensive, Balanced, or Counter-Attacking based on zone possession and ball control.
3. Ratings (0-100): attackRating, possessionRating, pressingRating — base these ONLY on the provided data.
4. Summary: 2-3 sentences interpreting the tactical profile.
5. Drill Recommendations: Generate 3 drills targeting the weakest areas. Be specific.
6. Training Schedule: Create a 5-day schedule (Mon-Fri) that sequences the recommended drills logically.
7. Role Exercises: Based on the detected formation, generate one exercise recommendation for each role slot in the formation (e.g., for "4-3-3": GK, LB, LCB, RCB, RB, LM, CM, RM, LW, ST, RW). Focus on positional/technical improvements relevant to that role. Do NOT reference individual player IDs or tracking data — these are formation role templates.

RULES:
- Do NOT invent statistics that contradict the provided data.
- Base all ratings and recommendations ONLY on the provided match statistics.
- For icon names, use standard Flutter/Material icon names (e.g., "accessibility_new", "bolt", "fitness_center", "directions_run", "self_improvement").
`;
  }

  private buildResponseSchema(): Schema {
    return {
      type: SchemaType.OBJECT,
      properties: {
        tacticalSummary: {
          type: SchemaType.OBJECT,
          properties: {
            formation: { type: SchemaType.STRING },
            style: {
              type: SchemaType.STRING,
              enum: ['Attacking', 'Defensive', 'Balanced', 'Counter-Attacking'],
            },
            attackRating: { type: SchemaType.INTEGER },
            possessionRating: { type: SchemaType.INTEGER },
            pressingRating: { type: SchemaType.INTEGER },
            summary: { type: SchemaType.STRING },
          },
          required: ['formation', 'style', 'attackRating', 'possessionRating', 'pressingRating', 'summary'],
        },
        drillRecommendations: {
          type: SchemaType.ARRAY,
          items: {
            type: SchemaType.OBJECT,
            properties: {
              title: { type: SchemaType.STRING },
              description: { type: SchemaType.STRING },
              icon: { type: SchemaType.STRING },
              duration: { type: SchemaType.STRING },
              difficulty: {
                type: SchemaType.STRING,
                enum: ['LOW', 'MEDIUM', 'HIGH'],
              },
            },
            required: ['title', 'description', 'icon', 'duration', 'difficulty'],
          },
        },
        trainingSchedule: {
          type: SchemaType.ARRAY,
          items: {
            type: SchemaType.OBJECT,
            properties: {
              day: { type: SchemaType.STRING },
              session: { type: SchemaType.STRING },
              time: { type: SchemaType.STRING },
              isActive: { type: SchemaType.BOOLEAN },
            },
            required: ['day', 'session', 'time', 'isActive'],
          },
        },
        roleExercises: {
          type: SchemaType.ARRAY,
          items: {
            type: SchemaType.OBJECT,
            properties: {
              role: { type: SchemaType.STRING },
              exercise: {
                type: SchemaType.OBJECT,
                properties: {
                  title: { type: SchemaType.STRING },
                  focus: { type: SchemaType.STRING },
                  description: { type: SchemaType.STRING },
                  duration: { type: SchemaType.STRING },
                  difficulty: {
                    type: SchemaType.STRING,
                    enum: ['LOW', 'MEDIUM', 'HIGH'],
                  },
                },
                required: ['title', 'focus', 'description', 'duration', 'difficulty'],
              },
            },
            required: ['role', 'exercise'],
          },
        },
      },
      required: ['tacticalSummary', 'drillRecommendations', 'trainingSchedule', 'roleExercises'],
    };
  }

  // -------------------------------------------------------------------------
  // Fallbacks
  // -------------------------------------------------------------------------

  private buildFallbackTacticalSummary(realStats: Record<string, any>): TacticalSummary {
    const attackRating = Math.round(
      (realStats.t1Attacking / 100) * 70 + (realStats.team1Possession / 100) * 30,
    );
    const possessionRating = Math.round(realStats.team1Possession);
    const pressingRating = Math.round(
      (realStats.t2Defensive / 100) * 50 + (realStats.team1Possession / 100) * 50,
    );

    let style: TacticalSummary['style'] = 'Balanced';
    if (realStats.t1Attacking > 40 && realStats.team1Possession > 55) style = 'Attacking';
    else if (realStats.t1Defensive > 40 && realStats.team1Possession < 45) style = 'Defensive';
    else if (realStats.t1Middle > 50 && realStats.team1Possession < 50) style = 'Counter-Attacking';

    const formation = this.guessFormation(realStats.team1FormationPositions ?? realStats.formationPositions);

    return {
      formation,
      style,
      attackRating: Math.min(100, Math.max(0, attackRating)),
      possessionRating: Math.min(100, Math.max(0, possessionRating)),
      pressingRating: Math.min(100, Math.max(0, pressingRating)),
      summary: `Team 1 controlled ${realStats.team1Possession}% of the ball with ${realStats.t1Attacking}% of possession in the attacking third. Style detected as ${style}.`,
    };
  }

  private buildFallbackDrillRecommendations(
    realStats: Record<string, any>,
    tacticalSummary: TacticalSummary,
  ): DrillRecommendation[] {
    const drills: DrillRecommendation[] = [];
    const weakZone = realStats.t1Attacking < 35 ? 'attacking' : realStats.t1Middle > 55 ? 'midfield' : 'defensive';

    if (tacticalSummary.possessionRating < 50) {
      drills.push({
        title: 'Rondo 5v2',
        description: 'Improve quick circulation and retention under pressure in tight areas.',
        icon: 'groups',
        duration: '15 min',
        difficulty: 'MEDIUM',
      });
    }

    if (tacticalSummary.pressingRating < 50) {
      drills.push({
        title: 'Press Trigger Drill',
        description: 'Coordinate the front line to step on the back pass and force turnovers.',
        icon: 'shield',
        duration: '20 min',
        difficulty: 'HIGH',
      });
    }

    if (tacticalSummary.attackRating < 50) {
      drills.push({
        title: 'Finishing Under Pressure',
        description: 'One-touch finishes and alternate feet in the final third.',
        icon: 'sports_soccer',
        duration: '12 min',
        difficulty: 'MEDIUM',
      });
    }

    if (drills.length === 0) {
      drills.push({
        title: 'Possession Box',
        description: 'Keep-ball in a confined area to improve composure and passing accuracy.',
        icon: 'groups',
        duration: '10 min',
        difficulty: 'LOW',
      });
      drills.push({
        title: 'Shape + Recovery',
        description: 'Defensive shape drill focusing on recovery runs and compactness.',
        icon: 'directions_run',
        duration: '15 min',
        difficulty: 'MEDIUM',
      });
    }

    return drills;
  }

  private buildFallbackRoleExercises(
    realStats: Record<string, any>,
    tacticalSummary: TacticalSummary,
  ): RoleExercise[] {
    const formation = tacticalSummary.formation;
    const slots = this.formationRoleSlots[formation] ?? this.formationRoleSlots['4-3-3']!;
    const weakZone = realStats.t1Attacking < 35 ? 'attacking' : realStats.t1Middle > 55 ? 'midfield' : 'defensive';

    const roleExerciseMap: Record<string, { title: string; focus: string; description: string; duration: string; difficulty: 'LOW' | 'MEDIUM' | 'HIGH' }> = {
      GK: { title: 'Shot-Stopping + Distribution', focus: 'Reaction saves and quick release', description: 'Reaction saves from close range followed by accurate distribution to start counter-attacks.', duration: '15 min', difficulty: 'MEDIUM' },
      LB: { title: 'Overlap + Cross', focus: 'Width and delivery', description: 'Timing overlaps on the flank and delivering quality crosses into the box.', duration: '12 min', difficulty: 'MEDIUM' },
      LCB: { title: 'Defensive Shaping', focus: 'Positioning and aerial duels', description: 'Maintain defensive line and win aerial duels against crosses.', duration: '10 min', difficulty: 'LOW' },
      RCB: { title: 'Defensive Shaping', focus: 'Positioning and aerial duels', description: 'Maintain defensive line and win aerial duels against crosses.', duration: '10 min', difficulty: 'LOW' },
      RB: { title: 'Overlap + Cross', focus: 'Width and delivery', description: 'Timing overlaps on the flank and delivering quality crosses into the box.', duration: '12 min', difficulty: 'MEDIUM' },
      LM: { title: 'Cut-Inside + Finish', focus: 'Goal threat from wide', description: 'Dribble inside the full-back and shoot with the stronger foot.', duration: '12 min', difficulty: 'MEDIUM' },
      CM: { title: 'Scanning + Tempo', focus: 'Spatial awareness', description: 'Receive on half-turn between lines and play forward under pressure.', duration: '15 min', difficulty: 'LOW' },
      RM: { title: 'Cut-Inside + Finish', focus: 'Goal threat from wide', description: 'Dribble inside the full-back and shoot with the stronger foot.', duration: '12 min', difficulty: 'MEDIUM' },
      LW: { title: '1v1 Dribbling', focus: 'Beating the full-back', description: 'Take on the defender 1v1 and create shooting opportunities.', duration: '10 min', difficulty: 'MEDIUM' },
      ST: { title: 'Finishing Under Pressure', focus: 'First-touch + shot placement', description: 'Alternate feet, one-touch finishes, and finishing across the keeper.', duration: '12 min', difficulty: 'MEDIUM' },
      RW: { title: '1v1 Dribbling', focus: 'Beating the full-back', description: 'Take on the defender 1v1 and create shooting opportunities.', duration: '10 min', difficulty: 'MEDIUM' },
      CDM: { title: 'Recycle + Break Lines', focus: 'Pivot play', description: 'Receive between center-backs and break lines with forward passes.', duration: '15 min', difficulty: 'MEDIUM' },
      CAM: { title: 'Half-Space Receiving', focus: 'Creation between lines', description: 'Receive in the half-spaces and play killer passes to forwards.', duration: '12 min', difficulty: 'HIGH' },
      LWB: { title: 'Endless Running', focus: 'Stamina and crossing', description: 'Make repeated overlapping runs and deliver balls into the box.', duration: '15 min', difficulty: 'HIGH' },
      RWB: { title: 'Endless Running', focus: 'Stamina and crossing', description: 'Make repeated overlapping runs and deliver balls into the box.', duration: '15 min', difficulty: 'HIGH' },
      CB: { title: 'Defensive Shaping', focus: 'Positioning and communication', description: 'Maintain the defensive line, communicate, and cover spaces.', duration: '10 min', difficulty: 'LOW' },
      LF: { title: 'Finishing Under Pressure', focus: 'First-touch + shot placement', description: 'Alternate feet, one-touch finishes in the final third.', duration: '12 min', difficulty: 'MEDIUM' },
      RF: { title: 'Finishing Under Pressure', focus: 'First-touch + shot placement', description: 'Alternate feet, one-touch finishes in the final third.', duration: '12 min', difficulty: 'MEDIUM' },
      LCM: { title: 'Scanning + Tempo', focus: 'Spatial awareness', description: 'Receive on half-turn between lines and switch play.', duration: '15 min', difficulty: 'LOW' },
      RCM: { title: 'Scanning + Tempo', focus: 'Spatial awareness', description: 'Receive on half-turn between lines and switch play.', duration: '15 min', difficulty: 'LOW' },
      LWM: { title: 'Crossing + Overlap', focus: 'Width and delivery', description: 'Combine with the wing-back and deliver crosses.', duration: '12 min', difficulty: 'MEDIUM' },
      RWM: { title: 'Crossing + Overlap', focus: 'Width and delivery', description: 'Combine with the wing-back and deliver crosses.', duration: '12 min', difficulty: 'MEDIUM' },
    };

    const fallbackExercise = { title: 'Positional Drill', focus: 'General awareness', description: 'Focus on positioning and movement relative to teammates.', duration: '10 min', difficulty: 'LOW' as const };

    return slots.map((role) => {
      const exercise = roleExerciseMap[role] ?? fallbackExercise;
      return {
        role,
        exercise: {
          title: exercise.title,
          focus: exercise.focus,
          description: exercise.description,
          duration: exercise.duration,
          difficulty: exercise.difficulty,
        },
      };
    });
  }

  private buildFallbackTrainingSchedule(
    tacticalSummary: TacticalSummary,
    drillRecommendations: DrillRecommendation[],
  ): TrainingSlot[] {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
    const slots: TrainingSlot[] = [];

    for (let i = 0; i < days.length; i++) {
      const drill = drillRecommendations[i % drillRecommendations.length];
      slots.push({
        day: days[i],
        session: drill?.title ?? 'Team Training',
        time: i === 0 ? '09:00 AM' : i === 2 ? '10:00 AM' : '04:00 PM',
        isActive: true,
      });
    }

    return slots;
  }

  private guessFormation(positions: Record<number, { x: number; y: number }>): string {
    const entries = Object.values(positions);
    if (entries.length < 5) return '4-3-3';

    const xs = entries.map(p => p.x).sort((a, b) => a - b);
    const capped = xs.slice(0, 11);
    if (capped.length < 5) return '4-3-3';

    const common = ['4-3-3', '4-4-2', '3-5-2', '4-2-3-1', '5-3-2', '4-5-1', '3-4-3', '4-1-4-1', '4-4-1-1', '5-4-1', '3-4-1-2', '4-3-1-2'];

    const tryMatch = (counts: number[]): string | null => {
      const fmt = counts.join('-');
      return common.find(f => f === fmt) ?? null;
    };

    const thirds = Math.max(1, Math.floor(capped.length / 3));
    const c1 = capped[thirds] ?? capped[capped.length - 1];
    const c2 = capped[2 * thirds] ?? capped[capped.length - 1];
    let d = 0, m = 0, f = 0;
    for (const x of capped) {
      if (x < c1) d++;
      else if (x < c2) m++;
      else f++;
    }
    const match = tryMatch([d, m, f]);
    if (match) return match;

    const gaps: { index: number; gap: number }[] = [];
    for (let i = 1; i < capped.length; i++) {
      gaps.push({ index: i, gap: capped[i] - capped[i - 1] });
    }
    gaps.sort((a, b) => b.gap - a.gap);
    const lineBreaks = new Set<number>();
    if (gaps.length >= 2) {
      lineBreaks.add(gaps[0].index);
      lineBreaks.add(gaps[1].index);
    }
    const counts: number[] = [];
    let current = 0;
    for (let i = 0; i < capped.length; i++) {
      current++;
      if (lineBreaks.has(i) && i < capped.length - 1) {
        counts.push(current);
        current = 0;
      }
    }
    if (current > 0) counts.push(current);
    while (counts.length < 3) counts.unshift(0);
    while (counts.length > 3) {
      if (counts[0] <= counts[counts.length - 1]) {
        counts[1] += counts[0];
        counts.shift();
      } else {
        counts[counts.length - 2] += counts[counts.length - 1];
        counts.pop();
      }
    }
    const gapMatch = tryMatch(counts);
    if (gapMatch) return gapMatch;

    return '4-3-3';
  }

  // -------------------------------------------------------------------------
  // Cache helpers
  // -------------------------------------------------------------------------

  private getCached(key: string): CoachInsights | null {
    const entry = this.cache.get(key);
    if (!entry) return null;
    if (Date.now() > entry.expiresAt) {
      this.cache.delete(key);
      return null;
    }
    return entry.data;
  }

  private setCache(key: string, data: CoachInsights): void {
    this.cache.set(key, {
      data,
      expiresAt: Date.now() + 30 * 60 * 1000,
    });
  }

  // -------------------------------------------------------------------------
  // Data access
  // -------------------------------------------------------------------------

  private async findLatestAnalyzedVideo(userId: string): Promise<Video | null> {
    try {
      const all = await this.videosRepository.find({
        where: { uploadedBy: userId },
        order: { uploadedAt: 'DESC' },
        take: 5,
      });
      console.log('[INSIGHTS] all videos for user=', all.map(v => v.id + '/' + v.analysisStatus).join(', ') || 'none');
      const video = all.find(v => v.analysisStatus === 'completed' || v.analysisStatus === 'queued' || v.analysisStatus === 'processing') ?? null;
      console.log('[INSIGHTS] selected video=', video ? video.id + '/' + video.analysisStatus : 'null');
      return video;
    } catch (err: any) {
      console.error('[INSIGHTS] findLatestAnalyzedVideo error:', err);
      return null;
    }
  }
}
