// What a lifter reads for a body measure: weight in their unit, lengths in
// inches beside pounds and centimetres beside kilograms, body fat in percent.
// Stored values stay pounds and inches; only these strings convert.
import type { BodyMetricType } from "@topset/schema/body.ts";
import { displayUnit, fromPounds } from "@topset/training/units.ts";

export const CM_PER_IN = 2.54;

export const BODY_NAMES: Readonly<Record<BodyMetricType, string>> = {
  bodyweight_lb: "Weight",
  body_fat_pct: "Body fat",
  waist_in: "Waist",
  chest_in: "Chest",
  hips_in: "Hips",
  neck_in: "Neck",
  shoulders_in: "Shoulders",
  upper_arm_in: "Upper arm",
  forearm_in: "Forearm",
  thigh_in: "Thigh",
  calf_in: "Calf",
};

/** "in" or "cm": the length a lifter reads beside their weight unit. */
export function lengthUnit(): "in" | "cm" {
  return displayUnit() === "kg" ? "cm" : "in";
}

/** One decimal at most: 182.44 → "182.4", 183 → "183". */
function tenth(value: number): string {
  return String(Math.round(Math.abs(value) * 10) / 10);
}

function converted(type: BodyMetricType, value: number): { amount: number; unit: string } {
  if (type === "bodyweight_lb") {
    const unit = displayUnit();
    return { amount: fromPounds(value, unit), unit: ` ${unit}` };
  }
  if (type === "body_fat_pct") {
    return { amount: value, unit: "%" };
  }
  const unit = lengthUnit();
  return { amount: unit === "cm" ? value * CM_PER_IN : value, unit: ` ${unit}` };
}

/** "182.4 lb", "82.7 kg", "33.5 in", "85.1 cm", "16%". */
export function bodyText(type: BodyMetricType, value: number): string {
  const { amount, unit } = converted(type, value);
  return `${tenth(amount)}${unit}`;
}

/** "down 1.6 lb in 4 weeks", "up 0.5 in in 4 weeks", "no change in 4 weeks". Direction only. */
export function bodyChangeText(type: BodyMetricType, change: number): string {
  const { amount } = converted(type, change);
  if (Math.round(Math.abs(amount) * 10) === 0) {
    return "no change in 4 weeks";
  }
  return `${change > 0 ? "up" : "down"} ${bodyText(type, Math.abs(change))} in 4 weeks`;
}
