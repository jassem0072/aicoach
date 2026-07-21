import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { StatsService } from './stats.service';
import { StatsController } from './stats.controller';
import { PlayerStat } from './player-stat.entity';

@Module({
  imports: [TypeOrmModule.forFeature([PlayerStat])],
  providers: [StatsService],
  controllers: [StatsController],
})
export class StatsModule {}
