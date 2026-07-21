import { Controller, Get, Param, Query, UseGuards } from '@nestjs/common';
import { FootballService } from './football.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('teams')
export class FootballController {
  constructor(private footballService: FootballService) {}

  @Get('search')
  async searchTeams(@Query('q') q: string) {
    if (!q || q.trim().length === 0) {
      return [];
    }
    return this.footballService.searchTeams(q);
  }

  @Get(':id')
  async getTeam(@Param('id') id: string) {
    return this.footballService.getTeam(Number(id));
  }

  @Get(':id/squad')
  async getSquad(@Param('id') id: string) {
    return this.footballService.getSquad(Number(id));
  }

  @Get(':id/fixtures')
  async getFixtures(
    @Param('id') id: string,
    @Query('last') last?: string,
    @Query('next') next?: string,
  ) {
    return this.footballService.getFixtures(
      Number(id),
      last ? Number(last) : 5,
      next ? Number(next) : 5,
    );
  }
}
