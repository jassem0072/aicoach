import { Entity, Column, PrimaryGeneratedColumn, CreateDateColumn } from 'typeorm';
import { User } from '../../users/user.entity';

@Entity('favorite_teams')
export class FavoriteTeam {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  userId: string;

  @Column()
  teamId: number;

  @Column()
  teamName: string;

  @Column({ nullable: true })
  teamCrest: string;

  @CreateDateColumn()
  createdAt: Date;
}
