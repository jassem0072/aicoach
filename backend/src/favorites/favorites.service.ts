import { Injectable, ConflictException, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { FavoriteTeam } from './entities/favorite-team.entity';

@Injectable()
export class FavoritesService {
  constructor(
    @InjectRepository(FavoriteTeam)
    private favoritesRepository: Repository<FavoriteTeam>,
  ) {}

  async getFavorites(userId: string): Promise<FavoriteTeam[]> {
    return this.favoritesRepository.find({
      where: { userId },
      order: { createdAt: 'DESC' },
    });
  }

  async addFavorite(userId: string, teamId: number, teamName: string, teamCrest?: string): Promise<FavoriteTeam> {
    const existing = await this.favoritesRepository.findOne({
      where: { userId, teamId },
    });

    if (existing) {
      return existing;
    }

    const favorite = this.favoritesRepository.create({
      userId,
      teamId,
      teamName,
      teamCrest: teamCrest || null,
    });

    return this.favoritesRepository.save(favorite);
  }

  async removeFavorite(userId: string, teamId: number): Promise<void> {
    await this.favoritesRepository.delete({ userId, teamId });
  }

  async isFavorite(userId: string, teamId: number): Promise<boolean> {
    const count = await this.favoritesRepository.count({ where: { userId, teamId } });
    return count > 0;
  }
}
