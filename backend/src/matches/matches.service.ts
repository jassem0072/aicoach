import { Injectable } from '@nestjs/common';
import { FavoritesService } from '../favorites/favorites.service';

@Injectable()
export class MatchesService {
  private readonly apiHost = 'https://v3.football.api-sports.io';
  private readonly apiKey = process.env.FOOTBALL_API_KEY || 'e7568251f6097df607f87d3d76cf1d23';

  constructor(private readonly favoritesService: FavoritesService) {}

  private resolveTeamAbbreviations(homeName: string, awayName: string): { home: string; away: string } {
    const homeWords = homeName.trim().split(/\s+/).filter((w) => w.length > 0);
    const awayWords = awayName.trim().split(/\s+/).filter((w) => w.length > 0);

    const homeFirst = homeWords[0].substring(0, 3).toUpperCase();
    const awayFirst = awayWords[0].substring(0, 3).toUpperCase();

    if (homeFirst !== awayFirst) {
      return { home: homeFirst, away: awayFirst };
    }

    let shared = 0;
    while (
      shared < homeWords.length &&
      shared < awayWords.length &&
      homeWords[shared].toUpperCase() === awayWords[shared].toUpperCase()
    ) {
      shared++;
    }

    const abbreviateRemaining = (words: string[], skipCount: number): string => {
      const remaining = words.slice(skipCount);
      if (remaining.length === 0) {
        return words[0].substring(0, 3).toUpperCase();
      }
      const letters = remaining.map((w) => w[0].toUpperCase()).join('');
      if (letters.length >= 3) {
        return letters.substring(0, 3);
      }
      return remaining[0].substring(0, 3).toUpperCase();
    };

    return {
      home: abbreviateRemaining(homeWords, shared),
      away: abbreviateRemaining(awayWords, shared),
    };
  }

  async getLiveMatch(userId: string) {
    try {
      const favorites = await this.favoritesService.getFavorites(userId);
      if (favorites.length === 0) {
        return null;
      }

      const favoriteIds = new Set(favorites.map((f) => f.teamId));

      const url = new URL(`${this.apiHost}/fixtures`);
      url.searchParams.set('live', 'all');

      const response = await fetch(url.toString(), {
        headers: {
          'x-rapidapi-key': this.apiKey,
          'x-rapidapi-host': 'v3.football.api-sports.io',
        },
      });

      if (!response.ok) {
        throw new Error(`HTTP ${response.status}`);
      }

      const data = await response.json();

      if (data.response && data.response.length > 0) {
        const favoriteLive = data.response.find((fixture: any) => {
          const homeId = fixture.teams?.home?.id;
          const awayId = fixture.teams?.away?.id;
          return favoriteIds.has(homeId) || favoriteIds.has(awayId);
        });

        if (favoriteLive) {
          const fixture = favoriteLive;
          const teams = fixture.teams;
          const goals = fixture.goals;
          const score = fixture.score;
          const league = fixture.league;
          const status = fixture.status || {};
          const fixtureData = fixture.fixture || {};

          const homeScore = goals.home ?? score.halftime?.home ?? 0;
          const awayScore = goals.away ?? score.halftime?.away ?? 0;
          const minute = status.elapsed ?? 0;

          const abbr = this.resolveTeamAbbreviations(teams.home.name, teams.away.name);

          return {
            id: String(fixtureData.id || fixture.fixture.id),
            homeTeam: abbr.home,
            awayTeam: abbr.away,
            homeTeamFull: teams.home.name,
            awayTeamFull: teams.away.name,
            homeScore,
            awayScore,
            minute,
            isLive: true,
            league: league.name,
            leagueCountry: league.country,
            homeTeamLogo: teams.home.logo,
            awayTeamLogo: teams.away.logo,
            leagueLogo: league.logo,
            xG: {
              home: (Math.random() * 2 + 0.5).toFixed(2),
              away: (Math.random() * 2 + 0.5).toFixed(2),
            },
          };
        }
      }

      return null;
    } catch (error) {
      console.error('Error fetching live match:', error);
      return null;
    }
  }

  async getUpcomingMatches() {
    try {
      const url = new URL(`${this.apiHost}/fixtures`);
      const today = new Date().toISOString().split('T')[0];
      const nextWeek = new Date(Date.now() + 7 * 86400000).toISOString().split('T')[0];

      url.searchParams.set('from', today);
      url.searchParams.set('to', nextWeek);
      url.searchParams.set('status', 'NS');

      const response = await fetch(url.toString(), {
        headers: {
          'x-rapidapi-key': this.apiKey,
          'x-rapidapi-host': 'v3.football.api-sports.io',
        },
      });

      if (!response.ok) {
        throw new Error(`HTTP ${response.status}`);
      }

      const data = await response.json();

      if (!data.response || data.response.length === 0) {
        return this.getFallbackUpcoming();
      }

      return data.response.slice(0, 5).map((fixture: any) => {
        const abbr = this.resolveTeamAbbreviations(fixture.teams.home.name, fixture.teams.away.name);
        return {
          id: String(fixture.fixture.id),
          homeTeam: abbr.home,
          awayTeam: abbr.away,
          date: fixture.fixture.date,
          league: fixture.league.name,
          homeTeamFull: fixture.teams.home.name,
          awayTeamFull: fixture.teams.away.name,
          homeTeamLogo: fixture.teams.home.logo,
          awayTeamLogo: fixture.teams.away.logo,
          leagueLogo: fixture.league.logo,
        };
      });
    } catch (error) {
      console.error('Error fetching upcoming matches:', error);
      return this.getFallbackUpcoming();
    }
  }

  async getLastResultsForTeam(teamId: number) {
    try {
      const url = new URL(`${this.apiHost}/fixtures`);
      url.searchParams.set('team', String(teamId));
      url.searchParams.set('last', '1');

      const response = await fetch(url.toString(), {
        headers: {
          'x-rapidapi-key': this.apiKey,
          'x-rapidapi-host': 'v3.football.api-sports.io',
        },
      });

      if (!response.ok) {
        throw new Error(`HTTP ${response.status}`);
      }

      const data = await response.json();

      if (!data.response || data.response.length === 0) {
        return null;
      }

      const fixture = data.response[0];
      const teams = fixture.teams;
      const goals = fixture.goals;
      const league = fixture.league;
      const status = fixture.status || {};
      const fixtureData = fixture.fixture || {};

      const isHome = teams.home.id === teamId;
      const teamScore = isHome ? goals.home : goals.away;
      const opponentScore = isHome ? goals.away : goals.home;
      const opponent = isHome ? teams.away : teams.home;

      const result = teamScore > opponentScore ? 'W' : teamScore < opponentScore ? 'L' : 'D';

      const abbr = this.resolveTeamAbbreviations(teams.home.name, teams.away.name);

      return {
        id: String(fixtureData.id),
        homeTeam: abbr.home,
        awayTeam: abbr.away,
        homeTeamFull: teams.home.name,
        awayTeamFull: teams.away.name,
        homeScore: goals.home ?? 0,
        awayScore: goals.away ?? 0,
        result,
        isLive: false,
        minute: status.elapsed ?? 90,
        league: league.name,
        leagueCountry: league.country,
        homeTeamLogo: teams.home.logo,
        awayTeamLogo: teams.away.logo,
        leagueLogo: league.logo,
      };
    } catch (error) {
      console.error('Error fetching last result for team:', error);
      return null;
    }
  }

  private getFallbackMatch() {
    return {
      id: '1',
      homeTeam: 'LIV',
      awayTeam: 'ARS',
      homeTeamFull: 'Liverpool',
      awayTeamFull: 'Arsenal',
      homeScore: 2,
      awayScore: 1,
      minute: 64,
      isLive: true,
      league: 'Premier League',
      leagueCountry: 'England',
      homeTeamLogo: '',
      awayTeamLogo: '',
      leagueLogo: '',
      xG: { home: 1.84, away: 1.12 },
    };
  }

  async getNextFavoriteMatch(userId: string): Promise<any> {
    try {
      const favorites = await this.favoritesService.getFavorites(userId);
      if (favorites.length === 0) {
        return null;
      }

      const today = new Date().toISOString().split('T')[0];
      const nextMonth = new Date(Date.now() + 30 * 86400000).toISOString().split('T')[0];

      const allFixtures: any[] = [];
      for (const fav of favorites) {
        try {
          const url = new URL(`${this.apiHost}/fixtures`);
          url.searchParams.set('team', String(fav.teamId));
          url.searchParams.set('from', today);
          url.searchParams.set('to', nextMonth);
          url.searchParams.set('status', 'NS');

          const response = await fetch(url.toString(), {
            headers: {
              'x-rapidapi-key': this.apiKey,
              'x-rapidapi-host': 'v3.football.api-sports.io',
            },
          });

          if (!response.ok) continue;

          const data = await response.json();
          if (data.response && data.response.length > 0) {
            allFixtures.push(...data.response);
          }
        } catch (e) {
          console.warn(`Error fetching fixtures for team ${fav.teamId}:`, e);
        }
      }

      if (allFixtures.length === 0) {
        return null;
      }

      allFixtures.sort((a, b) => {
        const dateA = new Date(a.fixture.date).getTime();
        const dateB = new Date(b.fixture.date).getTime();
        return dateA - dateB;
      });

      const nextFixture = allFixtures[0];
      const teams = nextFixture.teams;
      const goals = nextFixture.goals;
      const league = nextFixture.league;
      const fixtureData = nextFixture.fixture || {};
      const matchDate = new Date(fixtureData.date);

      const abbr = this.resolveTeamAbbreviations(teams.home.name, teams.away.name);

      return {
        id: String(fixtureData.id),
        homeTeam: abbr.home,
        awayTeam: abbr.away,
        homeTeamFull: teams.home.name,
        awayTeamFull: teams.away.name,
        homeScore: 0,
        awayScore: 0,
        minute: 0,
        isLive: false,
        league: league.name,
        leagueCountry: league.country,
        homeTeamLogo: teams.home.logo,
        awayTeamLogo: teams.away.logo,
        leagueLogo: league.logo,
        date: fixtureData.date,
        time: `${matchDate.getHours().toString().padStart(2, '0')}:${matchDate.getMinutes().toString().padStart(2, '0')}`,
        xG: { home: '0.00', away: '0.00' },
      };
    } catch (error) {
      console.error('Error fetching next favorite match:', error);
      return null;
    }
  }

  async getGlobalRecentResults(): Promise<any[]> {
    const popularTeamIds = [541, 33, 39, 157, 48, 529, 61, 1061];
    const results = await Promise.all(
      popularTeamIds.map((teamId: number) => this.getLastResultsForTeam(teamId))
    );
    return results.filter((result) => result !== null);
  }

  private getFallbackUpcoming() {
    return [];
  }
}
