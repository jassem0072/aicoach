import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { CoachController } from './coach.controller';
import { CoachService } from './coach.service';
import { TrainingScheduleController } from './training-schedule.controller';
import { TrainingScheduleService } from './training-schedule.service';
import { CoachTacticsBoardController } from './coach-tactics-board.controller';
import { CoachTacticsBoardService } from './coach-tactics-board.service';
import { Video } from '../videos/video.entity';
import { TrainingSchedule } from './training-schedule.entity';
import { CoachTacticsBoard } from './coach-tactics-board.entity';

@Module({
  imports: [TypeOrmModule.forFeature([Video, TrainingSchedule, CoachTacticsBoard])],
  controllers: [CoachController, TrainingScheduleController, CoachTacticsBoardController],
  providers: [CoachService, TrainingScheduleService, CoachTacticsBoardService],
  exports: [CoachService, TrainingScheduleService, CoachTacticsBoardService],
})
export class CoachModule {}
