import { Controller, Get, Param } from '@nestjs/common';
import { FootballService } from './football.service';

@Controller('matches/detail')
export class MatchController {
  constructor(private footballService: FootballService) {}

  @Get(':id')
  async getMatch(@Param('id') id: string) {
    const numericId = Number(id);
    if (numericId === 1) {
      return {
        fixture: { id: 1, date: new Date().toISOString(), status: { short: 'LIVE', long: 'Live' }, venue: { name: 'Anfield' } },
        teams: {
          home: { id: 1, name: 'LIV', logo: 'https://media.api-sports.io/football/teams/40.png' },
          away: { id: 2, name: 'ARS', logo: 'https://media.api-sports.io/football/teams/42.png' },
        },
        goals: { home: 2, away: 1 },
        league: { name: 'PREMIER LEAGUE' },
      };
    }
    if (numericId === 2) {
      return {
        fixture: { id: 2, date: new Date(Date.now() + 86400000).toISOString(), status: { short: 'NS', long: 'Not Started' }, venue: { name: 'Etihad Stadium' } },
        teams: {
          home: { id: 3, name: 'MCI', logo: 'https://media.api-sports.io/football/teams/50.png' },
          away: { id: 4, name: 'CHE', logo: 'https://media.api-sports.io/football/teams/49.png' },
        },
        goals: { home: null, away: null },
        league: { name: 'PREMIER LEAGUE' },
      };
    }
    if (numericId === 3) {
      return {
        fixture: { id: 3, date: new Date(Date.now() + 172800000).toISOString(), status: { short: 'NS', long: 'Not Started' }, venue: { name: 'Old Trafford' } },
        teams: {
          home: { id: 5, name: 'MUN', logo: 'https://media.api-sports.io/football/teams/33.png' },
          away: { id: 6, name: 'TOT', logo: 'https://media.api-sports.io/football/teams/47.png' },
        },
        goals: { home: null, away: null },
        league: { name: 'PREMIER LEAGUE' },
      };
    }
    return this.footballService.getMatch(numericId);
  }
}
