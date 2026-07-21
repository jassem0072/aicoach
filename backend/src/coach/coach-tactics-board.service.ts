import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { CoachTacticsBoard, TacticsBoardPosition } from './coach-tactics-board.entity';

@Injectable()
export class CoachTacticsBoardService {
  constructor(
    @InjectRepository(CoachTacticsBoard)
    private readonly tacticsBoardRepository: Repository<CoachTacticsBoard>,
  ) {}

  async findByUser(userId: string, team: number = 1): Promise<CoachTacticsBoard | null> {
    return this.tacticsBoardRepository.findOne({
      where: { userId, team },
    });
  }

  async savePositions(
    userId: string,
    team: number,
    positions: TacticsBoardPosition[],
    formation?: string,
  ): Promise<CoachTacticsBoard> {
    const existing = await this.findByUser(userId, team);

    if (existing) {
      existing.positions = positions;
      if (formation) {
        existing.formation = formation;
      }
      return this.tacticsBoardRepository.save(existing);
    }

    const newBoard = this.tacticsBoardRepository.create({
      userId,
      team,
      positions,
      formation: formation ?? null,
    });

    return this.tacticsBoardRepository.save(newBoard);
  }

  async resetToDefaults(
    userId: string,
    team: number,
    defaultPositions: TacticsBoardPosition[],
    formation: string,
  ): Promise<CoachTacticsBoard> {
    const existing = await this.findByUser(userId, team);

    if (existing) {
      existing.positions = defaultPositions;
      existing.formation = formation;
      return this.tacticsBoardRepository.save(existing);
    }

    const newBoard = this.tacticsBoardRepository.create({
      userId,
      team,
      positions: defaultPositions,
      formation,
    });

    return this.tacticsBoardRepository.save(newBoard);
  }

  async deleteByUser(userId: string, team: number): Promise<void> {
    await this.tacticsBoardRepository.delete({ userId, team });
  }
}
