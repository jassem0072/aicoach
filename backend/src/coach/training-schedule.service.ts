import { Injectable, NotFoundException, ForbiddenException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { TrainingSchedule } from './training-schedule.entity';

@Injectable()
export class TrainingScheduleService {
  constructor(
    @InjectRepository(TrainingSchedule)
    private readonly trainingScheduleRepository: Repository<TrainingSchedule>,
  ) {}

  async findAllByUser(userId: string): Promise<TrainingSchedule[]> {
    return this.trainingScheduleRepository.find({
      where: { userId },
      order: { createdAt: 'ASC' },
    });
  }

  async saveSchedule(userId: string, slots: Array<{ day: string; session: string; time: string }>): Promise<TrainingSchedule[]> {
    const existing = await this.findAllByUser(userId);
    
    for (const slot of slots) {
      const normalizedDay = slot.day.trim();
      const existingSlot = existing.find(s => s.day === normalizedDay);
      
      if (existingSlot) {
        await this.trainingScheduleRepository.update(existingSlot.id, {
          session: slot.session,
          time: slot.time,
          isAiGenerated: false,
          updatedAt: new Date(),
        });
      } else {
        const newSlot = this.trainingScheduleRepository.create({
          userId,
          day: normalizedDay,
          session: slot.session,
          time: slot.time,
          isAiGenerated: false,
        });
        await this.trainingScheduleRepository.save(newSlot);
      }
    }
    
    return this.findAllByUser(userId);
  }

  async regenerateSchedule(userId: string, slots: Array<{ day: string; session: string; time: string }>): Promise<TrainingSchedule[]> {
    await this.trainingScheduleRepository.delete({ userId });
    
    const newSlots = slots.map(slot => 
      this.trainingScheduleRepository.create({
        userId,
        day: slot.day.trim(),
        session: slot.session,
        time: slot.time,
        isAiGenerated: true,
      })
    );
    
    await this.trainingScheduleRepository.save(newSlots);
    return this.findAllByUser(userId);
  }

  async addSlot(userId: string, slot: { day: string; session: string; time: string }): Promise<TrainingSchedule> {
    const normalizedDay = slot.day.trim();
    const existing = await this.findAllByUser(userId);
    const existingSlot = existing.find(s => s.day === normalizedDay);
    
    if (existingSlot) {
      await this.trainingScheduleRepository.update(existingSlot.id, {
        session: slot.session,
        time: slot.time,
        isAiGenerated: false,
        updatedAt: new Date(),
      });
      return this.trainingScheduleRepository.findOne({ where: { id: existingSlot.id } }) as Promise<TrainingSchedule>;
    }
    
    const newSlot = this.trainingScheduleRepository.create({
      userId,
      day: normalizedDay,
      session: slot.session,
      time: slot.time,
      isAiGenerated: false,
    });
    await this.trainingScheduleRepository.save(newSlot);
    return newSlot;
  }

  async updateSlot(userId: string, id: string, updates: { session?: string; time?: string; day?: string }): Promise<TrainingSchedule> {
    const slot = await this.trainingScheduleRepository.findOne({ where: { id, userId } });
    if (!slot) {
      throw new NotFoundException('Schedule slot not found');
    }

    const payload: any = { ...updates, isAiGenerated: false, updatedAt: new Date() };
    if (payload.day) {
      payload.day = payload.day.trim();
    }
    await this.trainingScheduleRepository.update(id, payload);
    return this.trainingScheduleRepository.findOne({ where: { id } }) as Promise<TrainingSchedule>;
  }

  async deleteSlot(userId: string, id: string): Promise<void> {
    const slot = await this.trainingScheduleRepository.findOne({ where: { id, userId } });
    if (!slot) {
      throw new NotFoundException('Schedule slot not found');
    }
    await this.trainingScheduleRepository.delete(id);
  }

  async deleteAllForUser(userId: string): Promise<void> {
    await this.trainingScheduleRepository.delete({ userId });
  }
}
