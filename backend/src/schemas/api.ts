import { z } from "zod";

const date = z.iso.date();
const nullableText = (max: number) => z.string().trim().max(max).nullable().optional();
export const profileSchema = z.object({
  fullName: z.string().trim().min(1).max(120).nullable().optional(),
  onboardingCompleted: z.boolean().optional(),
}).strict();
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
const doctorContactFields = {
  name: z.string().trim().min(1).max(120),
    phone: z.string().trim().min(7).max(32).regex(/^\+?[0-9().\s-]+$/)
      .refine((phone) => (phone.match(/[0-9]/g) ?? []).length >= 7 && (phone.match(/[0-9]/g) ?? []).length <= 15,
        "Phone number must contain between 7 and 15 digits."),
  clinicName: nullableText(160),
  email: z.union([z.email().max(254), z.literal("")]).nullable().optional(),
  specialization: nullableText(120),
  location: nullableText(240),
  notes: nullableText(2000),
};
export const doctorContactSchema = z.object(doctorContactFields).strict();
export const doctorContactUpdateSchema = doctorContactSchema;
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

export const bloodSugarSchema = z.object({
  valueMgDl: z.number().positive().max(1500),
  readingContext: z.enum(["fasting", "post_meal", "random"]).default("random"),
  recordedAt: z.string().trim().datetime().optional(),
}).strict();

export const partnerRoleSchema = z.object({
  role: z.enum(["mother", "partner"]),
}).strict();

export const partnerPermissionsSchema = z.object({
  sharePregnancyOverview: z.boolean().optional(),
  shareEstimatedDueDate: z.boolean().optional(),
  shareMilestones: z.boolean().optional(),
  shareNutrition: z.boolean().optional(),
  shareMedicalInfo: z.boolean().optional(),
  shareBloodPressure: z.boolean().optional(),
  shareWeight: z.boolean().optional(),
  shareBloodSugar: z.boolean().optional(),
  shareSymptoms: z.boolean().optional(),
  shareMood: z.boolean().optional(),
  shareHealthUpdates: z.boolean().optional(),
  shareVisitSummaries: z.boolean().optional(),
  shareAppointments: z.boolean().optional(),
  shareBabyDevelopment: z.boolean().optional(),
}).strict();

export const partnerInviteCreateSchema = z.object({
  invitedEmail: z.string().trim().email().max(254).nullable().optional(),
  invitedPhone: z.string().trim().min(6).max(32).nullable().optional(),
  relationshipLabel: z.string().trim().min(1).max(60).default("Partner"),
  permissions: partnerPermissionsSchema.optional(),
}).strict();

export const partnerJoinSchema = z.object({
  inviteCode: z.string().trim().min(4).max(24),
}).strict();


export const partnerProfileSchema = z.object({
  fullName: z.string().trim().min(1).max(120).optional(),
  phoneNumber: z.string().trim().min(6).max(32).nullable().optional(),
  country: z.string().trim().min(1).max(100).nullable().optional(),
  relationship: z.string().trim().min(1).max(60).nullable().optional(),
  avatarUrl: z.string().trim().max(500).nullable().optional(),
  notificationPreferences: z.object({
    pregnancyUpdates: z.boolean().optional(),
    appointments: z.boolean().optional(),
    milestones: z.boolean().optional(),
    permissionChanges: z.boolean().optional(),
  }).strict().optional(),
  privacySettings: z.object({
    showPhoneToMother: z.boolean().optional(),
    showEmailToMother: z.boolean().optional(),
  }).strict().optional(),
}).strict();
