import { Injectable, InternalServerErrorException, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Team } from './entities/team.entity';
import { Player } from './entities/player.entity';
import { Fixture } from './entities/fixture.entity';

interface CacheEntry {
  data: any;
  expiresAt: number;
}

@Injectable()
export class FootballService {
  private readonly apiKey: string;
  private readonly apiHost: string;
  private readonly baseUrl = 'https://v3.football.api-sports.io/v3';
  private cache = new Map<string, CacheEntry>();

  constructor(
    private configService: ConfigService,
    @InjectRepository(Team)
    private teamRepository: Repository<Team>,
    @InjectRepository(Player)
    private playerRepository: Repository<Player>,
    @InjectRepository(Fixture)
    private fixtureRepository: Repository<Fixture>,
  ) {
    this.apiKey = this.configService.get<string>('FOOTBALL_API_KEY') || '';
    this.apiHost = this.configService.get<string>('FOOTBALL_API_HOST') || 'v3.football.api-sports.io';
  }

  private getCache(key: string, ttlMs: number): any | null {
    const entry = this.cache.get(key);
    if (entry && Date.now() < entry.expiresAt) {
      return entry.data;
    }
    this.cache.delete(key);
    return null;
  }

  private setCache(key: string, data: any, ttlMs: number): void {
    this.cache.set(key, { data, expiresAt: Date.now() + ttlMs });
  }

  private async request<T>(path: string, params?: Record<string, string>): Promise<T> {
    if (!this.apiKey) {
      throw new InternalServerErrorException('FOOTBALL_API_KEY is not configured on the server');
    }

    const url = new URL(path, this.baseUrl);
    if (params) {
      for (const [k, v] of Object.entries(params)) {
        url.searchParams.set(k, v);
      }
    }

    const res = await fetch(url.toString(), {
      method: 'GET',
      headers: {
        'x-apisports-key': this.apiKey,
      },
    });

    const data = await res.json();

    if (!res.ok || (data as any)?.errors?.requests) {
      const errorMsg = (data as any)?.errors?.requests || `API-Football error ${res.status}`;
      throw new InternalServerErrorException(errorMsg);
    }

    return data as Promise<T>;
  }
  async searchTeams(query: string): Promise<any[]> {
    const cacheKey = `search:${query.toLowerCase().trim()}`;
    const cached = this.getCache(cacheKey, 5 * 60 * 1000);
    if (cached) return cached;

    let teams: any[] = [];
    try {
      const data = await this.request<{ response: any[] }>('/teams', { search: query });
      teams = data.response.map((item: any) => item.team);
      if (teams.length > 0) {
        await this.persistTeams(teams);
      }
    } catch (e) {
      console.warn(`Search failed for "${query}":`, e);
    }

    if (teams.length === 0) {
      const words = query.trim().split(/\s+/);
      for (const word of words) {
        const countryQuery = word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
        try {
          const countryData = await this.request<{ response: any[] }>('/teams', { country: countryQuery });
          const countryTeams = countryData.response.map((item: any) => item.team);
          if (countryTeams.length > 0) {
            teams = countryTeams;
            await this.persistTeams(teams);
            break;
          }
        } catch (e) {
          console.warn(`Country search failed for "${countryQuery}":`, e);
        }
      }
    }

    if (teams.length === 0) {
      try {
        const lowerQuery = query.toLowerCase().trim();
        const dbTeams = await this.teamRepository
          .createQueryBuilder('team')
          .where('LOWER(team.name) LIKE :query', { query: `%${lowerQuery}%` })
          .limit(10)
          .getMany();
        teams = dbTeams.map((t) => ({
          id: t.externalId,
          name: t.name,
          logo: t.crest,
          country: t.country,
        }));
      } catch (e) {
        console.warn(`DB search failed for "${query}":`, e);
      }
    }

    this.setCache(cacheKey, teams, 60 * 60 * 1000);
    return teams;
  }

  private async persistTeams(teams: any[]): Promise<void> {
    try {
      for (const team of teams) {
        const existing = await this.teamRepository.findOneBy({ externalId: team.id });
        if (!existing) {
          await this.teamRepository.save({
            externalId: team.id,
            name: team.name,
            shortName: team.short_name || null,
            crest: team.logo || null,
            venue: team.venue_name || null,
            founded: team.founded || null,
            country: team.country || null,
            leagueName: null,
            leagueId: null,
          });
        }
      }
    } catch (e) {
      console.warn('Failed to persist teams:', e);
    }
  }

  async getTeam(externalId: number): Promise<any> {
    const cacheKey = `team:${externalId}`;
    const cached = this.getCache(cacheKey, 60 * 60 * 1000);
    if (cached) return cached;

    try {
      const data = await this.request<{ response: any[] }>('/teams', { id: String(externalId) });
      if (!data.response || data.response.length === 0) {
        throw new NotFoundException('Team not found');
      }

      const team = data.response[0].team;
      this.setCache(cacheKey, team, 60 * 60 * 1000);

      try {
        const existing = await this.teamRepository.findOneBy({ externalId: team.id });
        if (existing) {
          await this.teamRepository.update(existing.id, {
            name: team.name,
            shortName: team.short_name || null,
            crest: team.logo || null,
            venue: team.venue_name || null,
            founded: team.founded || null,
            country: team.country || null,
          });
        } else {
          await this.teamRepository.save({
            externalId: team.id,
            name: team.name,
            shortName: team.short_name || null,
            crest: team.logo || null,
            venue: team.venue_name || null,
            founded: team.founded || null,
            country: team.country || null,
            leagueName: null,
            leagueId: null,
          });
        }
      } catch (e) {
        console.warn(`Failed to sync team ${team.id}:`, e);
      }

      return team;
    } catch (e) {
      if (e instanceof NotFoundException) throw e;
      const dbTeam = await this.teamRepository.findOneBy({ externalId });
      if (dbTeam) {
        return {
          id: dbTeam.externalId,
          name: dbTeam.name,
          short_name: dbTeam.shortName,
          logo: dbTeam.crest,
          venue_name: dbTeam.venue,
          founded: dbTeam.founded,
          country: dbTeam.country,
        };
      }
      throw new NotFoundException('Team not found and API is rate-limited');
    }
  }

  async getSquad(teamId: number): Promise<any[]> {
    const cacheKey = `squad:${teamId}`;
    const cached = this.getCache(cacheKey, 60 * 60 * 1000);
    if (cached) return cached;

    try {
      const data = await this.request<{ response: any[] }>('/players/squads', { team: String(teamId) });
      const squad = data.response?.[0]?.players || [];
      this.setCache(cacheKey, squad, 60 * 60 * 1000);

      try {
        await this.playerRepository.save(
          squad.map((p: any) => ({
            externalId: p.id,
            teamId,
            name: p.name,
            number: p.number || null,
            position: p.position || null,
            photoUrl: p.photo || null,
            age: p.age || null,
            nationality: p.nationality || null,
          })),
        );
      } catch (e) {
        console.warn(`Failed to sync squad for team ${teamId}:`, e);
      }

      return squad;
    } catch (e) {
      const dbPlayers = await this.playerRepository.find({ where: { teamId } });
      if (dbPlayers.length > 0) {
        return dbPlayers.map((p) => ({
          id: p.externalId,
          name: p.name,
          number: p.number,
          position: p.position,
          photo: p.photoUrl,
          age: p.age,
          nationality: p.nationality,
        }));
      }
      return [];
    }
  }

  async getFixtures(teamId: number, last: number = 5, next: number = 5): Promise<{ last: any[]; next: any[] }> {
    const cacheKey = `fixtures:${teamId}:${last}:${next}`;
    const cached = this.getCache(cacheKey, 10 * 60 * 1000);
    if (cached) return cached;

    try {
      const currentYear = new Date().getFullYear();
      const season = currentYear;
      
      const data = await this.request<{ response: any[] }>('/fixtures', { team: String(teamId), season: String(season) });
      const allFixtures = (data.response || []).map((f: any) => this.normalizeFixture(f.fixture, f.teams, f.goals, f.league));

      const finished = allFixtures.filter((f: any) => f.fixture.status === 'FT' || f.fixture.status === 'AET' || f.fixture.status === 'PEN');
      const upcoming = allFixtures.filter((f: any) => f.fixture.status !== 'FT' && f.fixture.status !== 'AET' && f.fixture.status !== 'PEN');

      const result = {
        last: finished.slice(-last).reverse(),
        next: upcoming.slice(0, next),
      };

      this.setCache(cacheKey, result, 10 * 60 * 1000);
      return result;
    } catch (e) {
      const dbFixtures = await this.fixtureRepository.find({ 
        where: { homeTeamId: teamId },
        order: { date: 'DESC' },
      });
      const mapped = dbFixtures.map((f) => ({
        fixture: {
          id: f.externalId,
          date: f.date.toISOString(),
          status: f.status,
          venue: f.venue,
        },
        teams: {
          home: { id: f.homeTeamId, name: f.homeTeamName },
          away: { id: f.awayTeamId, name: f.awayTeamName },
        },
        goals: { home: f.homeScore, away: f.awayScore },
        league: { name: f.leagueName },
      }));

      const finished = mapped.filter((f: any) => f.fixture.status === 'FT' || f.fixture.status === 'AET' || f.fixture.status === 'PEN');
      const upcoming = mapped.filter((f: any) => f.fixture.status !== 'FT' && f.fixture.status !== 'AET' && f.fixture.status !== 'PEN');

      return {
        last: finished.slice(-last).reverse(),
        next: upcoming.slice(0, next),
      };
    }
  }

  async getMatch(externalId: number): Promise<any> {
    const cacheKey = `match:${externalId}`;
    const cached = this.getCache(cacheKey, 5 * 60 * 1000);
    if (cached) return cached;

    try {
      const data = await this.request<{ response: any[] }>('/fixtures', { id: String(externalId) });
      if (!data.response || data.response.length === 0) {
        throw new NotFoundException('Match not found');
      }

      const match = data.response[0];
      this.setCache(cacheKey, match, 5 * 60 * 1000);
      return match;
    } catch (e) {
      if (e instanceof NotFoundException) throw e;
      const dbFixture = await this.fixtureRepository.findOne({ where: { externalId } });
      if (dbFixture) {
        return {
          fixture: {
            id: dbFixture.externalId,
            date: dbFixture.date.toISOString(),
            status: { short: dbFixture.status },
            venue: { name: dbFixture.venue },
          },
          teams: {
            home: { id: dbFixture.homeTeamId, name: dbFixture.homeTeamName },
            away: { id: dbFixture.awayTeamId, name: dbFixture.awayTeamName },
          },
          goals: { home: dbFixture.homeScore, away: dbFixture.awayScore },
          league: { name: dbFixture.leagueName },
        };
      }
      throw new NotFoundException('Match not found and API is rate-limited');
    }
  }

  private normalizeFixture(fixture: any, teams: any, goals: any, league?: any) {
    return {
      fixture: {
        id: fixture.id,
        date: fixture.date,
        timestamp: fixture.timestamp,
        status: fixture.status?.short || 'NS',
        venue: fixture.venue?.name || null,
      },
      teams: {
        home: { id: teams.home.id, name: teams.home.name, logo: teams.home.logo },
        away: { id: teams.away.id, name: teams.away.name, logo: teams.away.logo },
      },
      goals: {
        home: goals?.home ?? null,
        away: goals?.away ?? null,
      },
      league: league ? {
        id: league.id,
        name: league.name,
        country: league.country,
        logo: league.logo,
      } : null,
    };
  }
}
