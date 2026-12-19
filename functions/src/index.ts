import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { GoogleGenAI, Type } from "@google/genai";

const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");

// Check AI Studio's model list and use the current Flash-Lite model name.
const MODEL = "gemini-3.1-flash-lite";

const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];

function resolveDate(today: string, intent: any): string | null {
  const [y, m, d] = today.split("-").map(Number);
  const base = new Date(Date.UTC(y, m - 1, d));
  const fmt = (dt: Date) => dt.toISOString().slice(0, 10);

  switch (intent.kind) {
    case "weekday": {
      const target = WEEKDAYS.indexOf(String(intent.weekday).toLowerCase());
      if (target < 0) return null;
      // Strictly after today: "wed" on a Wednesday means next week.
      let diff = (target - base.getUTCDay() + 7) % 7;
      if (diff === 0) diff = 7;
      base.setUTCDate(base.getUTCDate() + diff);
      return fmt(base);
    }
    case "in_days": {
      base.setUTCDate(base.getUTCDate() + Number(intent.days));
      return fmt(base);
    }
    case "date": {
      let dt = new Date(Date.UTC(y, Number(intent.month) - 1, Number(intent.day)));
      if (dt < base) dt = new Date(Date.UTC(y + 1, Number(intent.month) - 1, Number(intent.day)));
      return fmt(dt);
    }
    default:
      return null;
  }
}

export const parseTask = onCall({ secrets: [GEMINI_API_KEY] }, async (request) => {
  // Require sign-in in production so strangers can't spend your money.
  if (!request.auth && process.env.FUNCTIONS_EMULATOR !== "true") {
    throw new HttpsError("unauthenticated", "Sign in required.");
  }

  const { text, categories, today } = request.data ?? {};
  if (typeof text !== "string" || !text.trim() || text.length > 300 ||
      !Array.isArray(categories) || categories.length === 0 ||
      !/^\d{4}-\d{2}-\d{2}$/.test(today)) {
    throw new HttpsError("invalid-argument", "Bad input.");
  }

  const ai = new GoogleGenAI({ apiKey: GEMINI_API_KEY.value() });

  const response = await ai.models.generateContent({
    model: MODEL,
    contents: text,
    config: {
      systemInstruction:
        "You parse one line a user typed into a to-do app. " +
        "Return a clean title (fix abbreviations like 'hw' -> 'homework', capitalize naturally, " +
        "and remove the date/time words from the title). " +
        "Pick the single best category from the allowed list. " +
        "Describe the due date as an intent; never compute actual dates. " +
        "Use kind 'none' if no date is mentioned. Set unused fields to 'none' or 0. " +
        "Set time to 24h 'HH:MM' if a time is mentioned, otherwise ''.",
      responseMimeType: "application/json",
      responseSchema: {
        type: Type.OBJECT,
        properties: {
          title: { type: Type.STRING },
          category: { type: Type.STRING, enum: categories },
          kind: { type: Type.STRING, enum: ["none", "weekday", "in_days", "date"] },
          weekday: { type: Type.STRING, enum: ["none", ...WEEKDAYS] },
          days: { type: Type.INTEGER },
          month: { type: Type.INTEGER },
          day: { type: Type.INTEGER },
          time: { type: Type.STRING },
        },
        required: ["title", "category", "kind", "weekday", "days", "month", "day", "time"],
      },
    },
  });

  const parsed = JSON.parse(response.text ?? "{}");
  return {
    title: parsed.title,
    category: parsed.category,
    dueDate: resolveDate(today, parsed), // "YYYY-MM-DD" or null
    time: parsed.time || null,
  };
});