import { z } from "zod";

const date = z.iso.date();
const nullableText = (max: number) => z.string().trim().max(max).nullable().optional();
export const profileSchema = z.object({ fullName: z.string().trim().min(1).max(120).nullable().optional() }).strict();
const pregnancyBaseSchema = z.object({
  pregnancyStartDate: date.nullable().optional(), estimatedDueDate: date.nullable().optional(),
  pregnancyStatus: z.enum(["active", "completed", "loss", "archived"]).optional(),
}).strict();
const validPregnancyDates = <T extends { pregnancyStartDate?: string | null; estimatedDueDate?: string | null }>(value: T) =>
  !value.pregnancyStartDate || !value.estimatedDueDate || value.estimatedDueDate >= value.pregnancyStartDate;
export const pregnancySchema = pregnancyBaseSchema.refine(validPregnancyDates, { message: "Estimated due date must not precede the pregnancy start date." });
export const appointmentSchema = z.object({
  pregnancyProfileId: z.uuid().nullable().optional(), title: z.string().trim().min(1).max(160),
  appointmentType: z.string().trim().min(1).max(80).default("antenatal"), appointmentDate: date,
  appointmentTime: z.iso.time().nullable().optional(), location: nullableText(240), notes: nullableText(2000),
  status: z.enum(["scheduled", "completed", "cancelled"]).optional(),
}).strict();
export const appointmentUpdateSchema = appointmentSchema.partial().refine((v) => Object.keys(v).length > 0, { message: "Provide at least one field to update." });
export const pregnancyCreateSchema = pregnancyBaseSchema.extend({ pregnancyStatus: pregnancyBaseSchema.shape.pregnancyStatus.default("active") }).refine(validPregnancyDates, { message: "Estimated due date must not precede the pregnancy start date." });
