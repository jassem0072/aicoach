import { Controller, Get, Post, Delete, Body, UseGuards, Request, Query } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CoachTacticsBoardService } from './coach-tactics-board.service';
import { TacticsBoardPosition } from './coach-tactics-board.entity';

@Controller('coach/tactics-board')
export class CoachTacticsBoardController {
  constructor(private readonly tacticsBoardService: CoachTacticsBoardService) {}

  @UseGuards(JwtAuthGuard)
  @Get()
  async getBoard(@Request() req, @Query('team') team?: string) {
    const teamNum = team != null ? Number(team) : 1;
    return this.tacticsBoardService.findByUser(req.user.userId, teamNum);
  }

  @UseGuards(JwtAuthGuard)
  @Post()
  async saveBoard(
    @Request() req,
    @Body() body: { positions: TacticsBoardPosition[]; formation?: string; team?: number },
  ) {
    const teamNum = body.team ?? 1;
    return this.tacticsBoardService.savePositions(
      req.user.userId,
      teamNum,
      body.positions,
      body.formation,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Post('reset')
  async resetBoard(
    @Request() req,
    @Body() body: { positions: TacticsBoardPosition[]; formation: string; team?: number },
  ) {
    const teamNum = body.team ?? 1;
    return this.tacticsBoardService.resetToDefaults(
      req.user.userId,
      teamNum,
      body.positions,
      body.formation,
    );
  }

  @UseGuards(JwtAuthGuard)
  @Delete()
  async deleteBoard(@Request() req, @Query('team') team?: string) {
    const teamNum = team != null ? Number(team) : 1;
    await this.tacticsBoardService.deleteByUser(req.user.userId, teamNum);
    return { message: 'Tactics board cleared' };
  }
}
