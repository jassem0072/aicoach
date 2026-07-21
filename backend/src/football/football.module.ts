import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule } from '@nestjs/config';
import { FootballService } from './football.service';
import { FootballController } from './football.controller';
import { MatchController } from './match.controller';
import { Team } from './entities/team.entity';
import { Player } from './entities/player.entity';
import { Fixture } from './entities/fixture.entity';

@Module({
  imports: [
    ConfigModule,
    TypeOrmModule.forFeature([Team, Player, Fixture]),
  ],
  providers: [FootballService],
  controllers: [FootballController, MatchController],
  exports: [FootballService],
})
export class FootballModule {}
