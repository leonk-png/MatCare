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

export const maternalHealthProfileSchema = z.object({
  bloodType: z.enum(["A+", "A−", "B+", "B−", "AB+", "AB−", "O+", "O−", "unknown"]).optional(),
  heightCm: z.number().positive().max(300).nullable().optional(),
  allergies: z.array(z.string().trim().max(100)).max(50).optional(),
  preExistingConditions: z.array(z.string().trim().max(100)).max(50).optional(),
  emergencyContactName: nullableText(120),
  emergencyContactPhone: nullableText(40),
  emergencyContactRelation: nullableText(60),
}).strict();

export const bloodPressureSchema = z.object({
  systolic: z.number().int().min(40).max(300),
  diastolic: z.number().int().min(20).max(200),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const weightLogSchema = z.object({
  value: z.number().positive().max(500),
  unit: z.enum(["kg", "lb"]).default("kg"),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const moodLogSchema = z.object({
  mood: z.string().trim().min(1).max(80),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const symptomLogSchema = z.object({
  symptoms: z.array(z.string().trim().min(1).max(100)).min(1).max(50),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const kickCounterSchema = z.object({
  count: z.number().int().min(0),
  durationSeconds: z.number().int().min(0).nullable().optional(),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const contractionLogSchema = z.object({
  durationSeconds: z.number().int().positive(),
  intervalSeconds: z.number().int().min(0).nullable().optional(),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const subscriptionCheckoutSchema = z.object({
  planName: z.string().trim().min(1).max(100),
  provider: z.string().trim().min(1).max(50).default("mock"),
  returnUrl: z.string().url().optional(),
}).strict();

export const subscriptionWebhookSchema = z.object({
  provider: z.string().trim().min(1).max(50),
  providerReference: z.string().trim().min(1).max(255),
  status: z.enum(["trialing", "active", "past_due", "cancelled", "expired"]),
  planName: z.string().trim().min(1).max(100).optional(),
  startDate: date.optional(),
  endDate: date.nullable().optional(),
  userEmail: z.string().email().optional(),
}).strict();

