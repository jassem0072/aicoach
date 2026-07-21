import { Controller, Get, UseGuards, Request } from '@nestjs/common';
import { CoachService } from './coach.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('coach')
export class CoachController {
  constructor(private readonly coachService: CoachService) {}

  @UseGuards(JwtAuthGuard)
  @Get('insights')
  async getInsights(@Request() req) {
    const insights = await this.coachService.getInsights(req.user.userId);
    return insights;
  }

  @Get('tip')
  async getCoachingTip() {
    const tip = await this.coachService.getCoachingTip();
    return tip;
  }
}
