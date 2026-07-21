import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, UpdateDateColumn, Unique } from 'typeorm';

export interface TacticsBoardPosition {
  role: string;
  x: number;
  y: number;
}

@Entity('coach_tactics_board')
@Unique(['userId', 'team'])
export class CoachTacticsBoard {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  userId: string;

  @Column({ default: 1 })
  team: number;

  @Column({ nullable: true })
  formation: string;

  @Column('json')
  positions: TacticsBoardPosition[];

  @CreateDateColumn()
  createdAt: Date;

  @UpdateDateColumn()
  updatedAt: Date;
}
