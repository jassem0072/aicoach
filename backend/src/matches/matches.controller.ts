import { Controller, Get, UseGuards, Request, Param } from '@nestjs/common';
import { MatchesService } from './matches.service';
import { FavoritesService } from '../favorites/favorites.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('matches')
export class MatchesController {
  constructor(
    private matchesService: MatchesService,
    private favoritesService: FavoritesService,
  ) {}

  @UseGuards(JwtAuthGuard)
  @Get('live')
  async getLiveMatch(@Request() req) {
    return this.matchesService.getLiveMatch(req.user.userId);
  }

  @Get('upcoming')
  async getUpcomingMatches() {
    return this.matchesService.getUpcomingMatches();
  }

  @UseGuards(JwtAuthGuard)
  @Get('next-favorite')
  async getNextFavoriteMatch(@Request() req) {
    const match = await this.matchesService.getNextFavoriteMatch(req.user.userId);
    return match;
  }

  @UseGuards(JwtAuthGuard)
  @Get('last-results')
  async getLastResultsForFavorites(@Request() req) {
    const favorites = await this.favoritesService.getFavorites(req.user.userId);
    const teamIds = favorites.map((f) => f.teamId);

    if (teamIds.length > 0) {
      const results = await Promise.all(
        teamIds.map((teamId: number) => this.matchesService.getLastResultsForTeam(teamId))
      );
      const filtered = results.filter((result) => result !== null);
      if (filtered.length > 0) {
        return filtered;
      }
    }

    return this.matchesService.getGlobalRecentResults();
  }

  @Get('last-results/:teamId')
  async getLastResultForTeam(@Param('teamId') teamId: string) {
    const result = await this.matchesService.getLastResultsForTeam(Number(teamId));
    return result || {};
  }
}
