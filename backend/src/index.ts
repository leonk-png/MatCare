import { app } from "./app.js";
import { createDatabase } from "./config/database.js";
import { sendScheduledAppointmentReminders } from "./services/notifications-api.js";

export default {
  fetch: app.fetch,
  scheduled(_controller: ScheduledController, env: Env, ctx: ExecutionContext) {
    if (!env.DATABASE_URL) return;
    ctx.waitUntil(sendScheduledAppointmentReminders(createDatabase(env.DATABASE_URL), env));
  },
};
