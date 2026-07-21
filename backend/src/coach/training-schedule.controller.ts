import { Controller, Get, Post, Put, Delete, Body, UseGuards, Request, Param } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { TrainingScheduleService } from './training-schedule.service';

@Controller('coach/training-schedule')
export class TrainingScheduleController {
  constructor(private readonly trainingScheduleService: TrainingScheduleService) {}

  @UseGuards(JwtAuthGuard)
  @Get()
  async getSchedule(@Request() req) {
    return this.trainingScheduleService.findAllByUser(req.user.userId);
  }

  @UseGuards(JwtAuthGuard)
  @Post()
  async saveSchedule(@Request() req, @Body() slots: Array<{ day: string; session: string; time: string }>) {
    return this.trainingScheduleService.saveSchedule(req.user.userId, slots);
  }

  @UseGuards(JwtAuthGuard)
  @Post('regenerate')
  async regenerateSchedule(@Request() req, @Body() slots: Array<{ day: string; session: string; time: string }>) {
    return this.trainingScheduleService.regenerateSchedule(req.user.userId, slots);
  }

  @UseGuards(JwtAuthGuard)
  @Post('slot')
  async addSlot(@Request() req, @Body() slot: { day: string; session: string; time: string }) {
    return this.trainingScheduleService.addSlot(req.user.userId, slot);
  }

  @UseGuards(JwtAuthGuard)
  @Put(':id')
  async updateSlot(@Request() req, @Param('id') id: string, @Body() updates: { session?: string; time?: string; day?: string }) {
    return this.trainingScheduleService.updateSlot(req.user.userId, id, updates);
  }

  @UseGuards(JwtAuthGuard)
  @Delete(':id')
  async deleteSlot(@Request() req, @Param('id') id: string) {
    await this.trainingScheduleService.deleteSlot(req.user.userId, id);
    return { message: 'Slot deleted' };
  }

  @UseGuards(JwtAuthGuard)
  @Delete()
  async deleteSchedule(@Request() req) {
    await this.trainingScheduleService.deleteAllForUser(req.user.userId);
    return { message: 'Schedule deleted' };
  }
}
