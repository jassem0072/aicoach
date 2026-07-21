import { Entity, Column, PrimaryGeneratedColumn, CreateDateColumn } from 'typeorm';

@Entity('players')
export class Player {
  @PrimaryGeneratedColumn('increment')
  id: number;

  @Column()
  externalId: number;

  @Column()
  teamId: number;

  @Column()
  name: string;

  @Column({ nullable: true })
  number: number;

  @Column({ nullable: true })
  position: string;

  @Column({ nullable: true })
  photoUrl: string;

  @Column({ nullable: true })
  age: number;

  @Column({ nullable: true })
  nationality: string;

  @CreateDateColumn()
  lastSyncAt: Date;
}
