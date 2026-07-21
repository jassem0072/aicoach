import { Controller, Get, Post, Body, Request, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { StatsService } from './stats.service';

@Controller('stats')
@UseGuards(JwtAuthGuard)
export class StatsController {
  constructor(private statsService: StatsService) {}

  @Get('latest')
  async getLatest(@Request() req) {
    const stats = await this.statsService.getLatestStats(req.user.userId);
    // Return empty object if no stats found instead of null
    return stats || {
      passAccuracy: 0,
      distance: 0,
      topSpeed: 0,
      message: 'No stats available yet'
    };
  }

  @Get('all')
  async getAll(@Request() req) {
    return this.statsService.getAllStats(req.user.userId);
  }

  @Post()
  async create(@Request() req, @Body() statData: any) {
    return this.statsService.createStat(req.user.userId, statData);
  }
}
