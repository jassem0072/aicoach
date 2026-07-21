import { Entity, Column, PrimaryGeneratedColumn, ManyToOne, JoinColumn, CreateDateColumn } from 'typeorm';
import { User } from '../users/user.entity';

@Entity('player_stats')
export class PlayerStat {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @ManyToOne(() => User)
  @JoinColumn({ name: 'userId' })
  user: User;

  @Column()
  userId: string;

  @Column('float')
  passAccuracy: number;

  @Column('float')
  distance: number; // in KM

  @Column('float')
  topSpeed: number; // in KM/H

  @Column('float', { nullable: true })
  dribblingAccuracy: number;

  @Column('float', { nullable: true })
  shotPower: number; // in KM/H

  @Column('float', { nullable: true })
  staminaLevel: number;

  @Column({ nullable: true })
  tacticalAwareness: string;

  @Column({ nullable: true })
  matchId: string;

  @CreateDateColumn()
  recordedAt: Date;
}
