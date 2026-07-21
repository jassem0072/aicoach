import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { PlayerStat } from './player-stat.entity';

@Injectable()
export class StatsService {
  constructor(
    @InjectRepository(PlayerStat)
    private statsRepository: Repository<PlayerStat>,
  ) {}

  async getLatestStats(userId: string): Promise<PlayerStat> {
    return this.statsRepository.findOne({
      where: { userId },
      order: { recordedAt: 'DESC' },
    });
  }

  async getAllStats(userId: string): Promise<PlayerStat[]> {
    return this.statsRepository.find({
      where: { userId },
      order: { recordedAt: 'DESC' },
      take: 10,
    });
  }

  async createStat(userId: string, statData: Partial<PlayerStat>): Promise<PlayerStat> {
    const stat = this.statsRepository.create({
      ...statData,
      userId,
    });
    return this.statsRepository.save(stat);
  }
}
