// Supabase Edge Function: scan-food
// AI Food Scanner Engine powered by Google Gemini Vision.
// Receives an image (base64) and uses Google Gemini Vision model
// to detect the food item and estimate portion & macronutrients.
// Zero client credentials: GEMINI_API_KEY is read securely from server-side environment.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  CORS_HEADERS,
  FREE_AI_SCAN_DAILY_LIMIT,
  authenticateUser,
  getUtcDayKey,
  jsonResponse,
  refundQuotaOnFailure,
  reserveQuota,
} from "../_shared/quota.ts";

// Server-side hard limit for incoming image payload: 2 MB
const MAX_IMAGE_BASE64_BYTES = 2 * 1024 * 1024; // 2,097,152 bytes (~2 MB)

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  // 1. Enforce authentication first: only authenticated users may use AI scan quota
  const { user, supabaseClient, errorResponse } = await authenticateUser(req);
  if (errorResponse || !supabaseClient) {
    return errorResponse!;
  }

  // 2. Parse & validate request body BEFORE reserving quota so invalid payloads don't waste quota
  let body: any;
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON payload" }, 400);
  }

  if (!body || typeof body !== "object") {
    return jsonResponse({ error: "Invalid request body" }, 400);
  }

  const rawImage = body.imageBase64 ?? body.image_base64;
  const mimeType = body.mimeType || body.mime_type || "image/jpeg";
  const scanMode = body.scanMode === "nutrition_label" ? "nutrition_label" : "food_photo";
  const barcodeHint = typeof body.barcode === "string" && body.barcode.trim().length > 0
    ? body.barcode.trim()
    : null;
  const productHint = typeof body.productHint === "string" && body.productHint.trim().length > 0
    ? body.productHint.trim()
    : null;

  if (!rawImage) {
    return jsonResponse({ error: "Missing imageBase64 parameter" }, 400);
  }

  if (typeof rawImage !== "string") {
    return jsonResponse({ error: "Invalid imageBase64 parameter: expected string" }, 400);
  }

  if (rawImage.length > MAX_IMAGE_BASE64_BYTES) {
    return jsonResponse({ error: "Image payload too large" }, 413);
  }

  const cleanBase64 = rawImage.replace(/^data:image\/[a-z]+;base64,/, "");
  if (!cleanBase64) {
    return jsonResponse({ error: "Missing imageBase64 parameter" }, 400);
  }

  // 3. Verify Gemini API key is configured before reserving quota
  const geminiKey = Deno.env.get("GEMINI_API_KEY");
  if (!geminiKey) {
    return jsonResponse(
      { error: "GEMINI_API_KEY is not configured in Supabase Edge Function secrets" },
      500
    );
  }

  // 4. Atomically validate entitlement & reserve Free daily quota
  const periodKey = getUtcDayKey();
  const reservation = await reserveQuota(
    supabaseClient,
    "scan_food",
    periodKey,
    FREE_AI_SCAN_DAILY_LIMIT
  );
  if (!reservation.allowed || reservation.errorResponse || !reservation.quota) {
    return reservation.errorResponse!;
  }
  const quota = reservation.quota;

  try {

    // Explicit model IDs only — predictable routing & quota.
    // Primary model: gemini-3.1-flash-lite (15 RPM / 250K TPM / 500 RPD).
    // Explicit compatible fallback: gemini-3.1-flash-lite-preview.
    // Generic "latest" aliases removed (no gemini-flash-latest, gemini-flash-lite-latest).
    // Heavy models removed (no gemini-3.6-flash, gemini-3.5-flash).
    const candidateModels = [
      "gemini-3.1-flash-lite",
      "gemini-3.1-flash-lite-preview",
    ];

    const promptText = scanMode === "nutrition_label"
      ? `You are a certified clinical nutritionist and Indonesian BPOM / global packaging Nutrition Facts OCR AI.
Read the printed "Informasi Nilai Gizi" (Nutrition Facts) label in the provided packaged food photo with exact precision.
${productHint ? `Known product context: "${productHint}".` : ""}
${barcodeHint ? `Scanned barcode: "${barcodeHint}".` : ""}
Extract values PER SERVING ("per sajian" / "Takaran Saji") exactly as printed on the label (or per 100g/100ml if no serving size is printed):
1. "foodName": Product name and brand if visible on the packaging (or use the known product context if only the nutrition table is visible; otherwise a concise Indonesian/English packaged product name).
2. "brand": Brand name if visible, or null.
3. "portionDescription": Serving description from "Takaran Saji" / "Serving size" (e.g. "1 bungkus", "1 botol", "1 takaran saji").
4. "portionGrams": Numeric serving weight/volume in grams or ml (number only, e.g. 85 or 200; default 100 if omitted).
5. "calories": "Energi Total" / Calories per serving in kcal/kkal (integer; convert kJ to kcal by dividing by 4.184 if only kJ is printed).
6. "proteinG": "Protein" per serving in grams (number).
7. "carbsG": "Karbohidrat Total" / Total Carbohydrate per serving in grams (number).
8. "fatG": "Lemak Total" / Total Fat per serving in grams (number).
9. "category": Best matching category from ["Snacks", "Drinks", "Rice", "Carbs", "Meat", "Protein", "Plant", "Veggies"].
10. "confidence": Confidence score between 0.0 and 1.0 reflecting label readability.
11. "ingredients": Recognized ingredients if visible, otherwise [].

Return ONLY a valid JSON object strictly matching this schema:
{
  "foodName": string,
  "brand": string | null,
  "portionDescription": string,
  "portionGrams": number,
  "calories": number,
  "proteinG": number,
  "carbsG": number,
  "fatG": number,
  "category": string,
  "confidence": number,
  "ingredients": string[]
}`
      : `You are a certified clinical nutritionist and food vision AI.
Analyze the provided food photo with high accuracy. Identify:
1. Primary food or dish name (in English, concise and descriptive).
2. Estimated portion size description (e.g. "1 medium plate", "1 bowl", "150g portion").
3. Estimated portion weight in grams (number only).
4. Estimated Calories (kcal, integer).
5. Estimated Protein in grams (number).
6. Estimated Carbohydrates in grams (number).
7. Estimated Fat in grams (number).
8. Confidence score between 0.0 and 1.0.
9. List of recognized ingredients.

Return ONLY a valid JSON object strictly matching this schema:
{
  "foodName": string,
  "portionDescription": string,
  "portionGrams": number,
  "calories": number,
  "proteinG": number,
  "carbsG": number,
  "fatG": number,
  "confidence": number,
  "ingredients": string[]
}`;

    const geminiPayload = {
      contents: [
        {
          parts: [
            { text: promptText },
            {
              inline_data: {
                mime_type: mimeType,
                data: cleanBase64,
              },
            },
          ],
        },
      ],
      generationConfig: {
        temperature: 0.2,
        response_mime_type: "application/json",
      },
    };

    let textOutput: string | null = null;
    let successfulModel: string | null = null;
    let lastError: string = "";

    for (const model of candidateModels) {
      const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${geminiKey}`;
      try {
        const res = await fetch(endpoint, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(geminiPayload),
        });

        if (res.ok) {
          const result = await res.json();
          const candidate = result.candidates?.[0];
          const text = candidate?.content?.parts?.[0]?.text;
          if (text) {
            textOutput = text;
            successfulModel = model;
            break;
          }
        } else {
          lastError = await res.text();
          console.warn(`Model ${model} returned HTTP ${res.status}:`, lastError);
        }
      } catch (err: any) {
        lastError = err.message;
        console.warn(`Model ${model} invocation error:`, lastError);
      }
    }

    if (!textOutput || !successfulModel) {
      await refundQuotaOnFailure(user.id, "scan_food", periodKey, quota.isPremium);
      return jsonResponse(
        {
          error: "Gemini Vision API error across available models",
          details: lastError,
          isSimulator: false,
        },
        502
      );
    }

    let parsedNutrition: any;
    try {
      parsedNutrition = JSON.parse(textOutput);
    } catch {
      const jsonMatch = textOutput.match(/\{[\s\S]*\}/);
      if (jsonMatch) {
        parsedNutrition = JSON.parse(jsonMatch[0]);
      } else {
        throw new Error("Unable to parse structured JSON from vision response");
      }
    }

    const foodName = parsedNutrition.foodName || productHint || "Recognized Meal";
    const brandName = typeof parsedNutrition.brand === "string" && parsedNutrition.brand.trim().length > 0
      ? parsedNutrition.brand.trim()
      : null;
    const portionGrams = Number(parsedNutrition.portionGrams) || 100;
    const calories = Math.round(Number(parsedNutrition.calories) || 0);
    const proteinG = Math.round((Number(parsedNutrition.proteinG) || 0) * 10) / 10;
    const carbsG = Math.round((Number(parsedNutrition.carbsG) || 0) * 10) / 10;
    const fatG = Math.round((Number(parsedNutrition.fatG) || 0) * 10) / 10;
    const confidence = Math.min(Math.max(Number(parsedNutrition.confidence) || 0.85, 0.1), 0.99);
    const ingredients = Array.isArray(parsedNutrition.ingredients) ? parsedNutrition.ingredients : [];
    const portionDescription = parsedNutrition.portionDescription || `${portionGrams}g`;
    const resolvedCategory = scanMode === "nutrition_label" && typeof parsedNutrition.category === "string" && parsedNutrition.category.trim().length > 0
      ? parsedNutrition.category.trim()
      : "AI Scan";

    const servingLabel = portionDescription.toLowerCase().includes("g") || portionDescription.toLowerCase().includes("ml")
      ? portionDescription
      : `${portionDescription} (${portionGrams}g)`;
    const foodId = scanMode === "nutrition_label" ? `ai_label_${Date.now()}` : `ai_${Date.now()}`;

    const normalizedFood = {
      id: foodId,
      name: foodName,
      brand: brandName,
      barcode: barcodeHint,
      servingLabel: servingLabel,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      category: resolvedCategory,
      portionGrams: portionGrams,
      source: scanMode === "nutrition_label" ? "ai_label_ocr" : "ai_scan",
      servings: [
        {
          servingId: `${foodId}_s1`,
          servingDescription: servingLabel,
          metricServingAmount: portionGrams,
          metricServingUnit: "g",
          numberOfUnits: 1.0,
          measurementDescription: servingLabel,
          calories: calories,
          proteinG: proteinG,
          carbsG: carbsG,
          fatG: fatG,
        },
      ],
      confidence: confidence,
      ingredients: ingredients,
    };

    return jsonResponse({
      success: true,
      food: normalizedFood,
      provider: "gemini",
      model: successfulModel,
      isSimulator: false,
      quota,
    });
  } catch (err: any) {
    console.error("Internal scan-food error:", err.message);
    await refundQuotaOnFailure(user.id, "scan_food", periodKey, quota.isPremium);
    return jsonResponse(
      {
        error: `Food scan failed: ${err.message}`,
        isSimulator: false,
      },
      500
    );
  }
});
