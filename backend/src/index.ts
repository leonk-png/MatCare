import { app } from "./app.js";
import { createDatabase } from "./config/database.js";
import {
  sendScheduledAppointmentReminders,
  sendScheduledEducationAndMilestoneNotifications,
} from "./services/notifications-api.js";

export default {
  fetch: app.fetch,
  scheduled(_controller: ScheduledController, env: Env, ctx: ExecutionContext) {
    if (!env.DATABASE_URL) return;
    const db = createDatabase(env.DATABASE_URL);
    ctx.waitUntil(
      Promise.allSettled([
        sendScheduledAppointmentReminders(db, env),
        sendScheduledEducationAndMilestoneNotifications(db, env),
      ]),
    );
  },
};

