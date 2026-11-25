// functions/index.js
// PLUVIALERT Cloud Functions — LLM Plain Language Engine + ML Risk Assessment
"use strict";

const { onRequest } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
const Anthropic = require("@anthropic-ai/sdk");

admin.initializeApp();
const db = admin.firestore();

const anthropic = new Anthropic({
  apiKey: process.env.CLAUDE_API_KEY,
});

// ─── Random Forest MVP (5 decision trees) ────────────────────────────────────
// Input features: [rainfallMmH, forecast2h, humidity01, temp01, wind01, alert01]
// Output: 0=aman, 1=waspada, 2=darurat + confidence score
// CATATAN: Saat dataset historis Malang tersedia, ganti rules ini dengan
//          sklearn RandomForestClassifier lalu export via sklearn-porter ke JS
function randomForestClassify(features) {
  const [rain, f2h, hum, temp, wind, alert] = features;

  const tree1 = () => {
    if (alert >= 0.5) return f2h > 15 ? 2 : rain > 8 ? 2 : 1;
    if (rain > 25) return 2;
    if (rain > 12) return hum > 0.88 ? 1 : 0;
    if (f2h > 20) return 1;
    return 0;
  };

  const tree2 = () => {
    if (hum > 0.92 && rain > 10) return 2;
    if (hum > 0.85 && rain > 6) return f2h > 12 ? 2 : 1;
    if (rain > 20) return 2;
    if (f2h > 15 && hum > 0.80) return 1;
    return 0;
  };

  const tree3 = () => {
    // Risk score kombinasi
    const score = rain * 0.35 + f2h * 0.30 + hum * 18 + alert * 16 + wind * 8;
    if (score > 24) return 2;
    if (score > 11) return 1;
    return 0;
  };

  const tree4 = () => {
    // Fokus forecast: hujan kiriman dari hulu
    if (f2h > 25 || (f2h > 15 && rain > 10)) return 2;
    if (f2h > 12 || (f2h > 8 && alert >= 0.5)) return 1;
    if (rain > 18) return 2;
    return 0;
  };

  const tree5 = () => {
    // Tree konservatif: kombinasi semua faktor
    if (alert >= 0.5 && hum > 0.82) return 2;
    if (alert >= 0.5) return 1;
    if (rain > 22 && f2h > 12) return 2;
    if (hum > 0.95 || (rain > 10 && wind > 0.3)) return 1;
    return 0;
  };

  const votes = [tree1(), tree2(), tree3(), tree4(), tree5()];
  const counts = [0, 0, 0];
  votes.forEach((v) => counts[v]++);

  const prediction = counts.indexOf(Math.max(...counts));
  const confidence = Math.max(...counts) / 5;
  return { prediction, confidence, votes };
}

// ─── LLM Plain Language Engine (Core Feature USP) ────────────────────────────
async function generatePlainLanguageAlert(params) {
  const {
    riskLevel, confidence, floodPointName,
    rain, forecast2h, humidity, hasAlert,
    bmkgAlertMsg, historicalCount, drainageCapacity,
  } = params;

  const riskLabel = riskLevel === 2 ? "DARURAT"
    : riskLevel === 1 ? "WASPADA" : "AMAN";

  const systemPrompt =
`Kamu adalah sistem AI PLUVIALERT untuk peringatan dini banjir Kota Malang.
TUGAS: Ubah data teknis berikut menjadi 1-2 kalimat bahasa Indonesia SANGAT SEDERHANA untuk warga awam.

ATURAN KETAT (WAJIB DIIKUTI):
1. MAKSIMAL 35 kata
2. DILARANG pakai istilah teknis: mm/jam, threshold, probabilitas, m³/s, kelembaban relatif
3. Gunakan kata sehari-hari: "hujan deras", "potensi banjir", "air naik", "genangan", "kiriman air"
4. Selalu sertakan 1 (satu) AKSI KONKRET yang bisa langsung dilakukan warga BIASA
5. Nada disesuaikan risiko: AMAN=santai informatif, WASPADA=waspada tegas, DARURAT=mendesak panik-terkendali
6. Format output: [Kondisi sekarang]. [Satu aksi konkret].
7. Jangan menyebutkan angka teknis cuaca, cukup "hujan ringan/sedang/deras/sangat deras"
8. Selalu menyebut nama lokasi dengan singkat`;

  const userPrompt =
`Data teknis untuk diterjemahkan:
- Lokasi: ${floodPointName}
- Status risiko: ${riskLabel} (keyakinan AI: ${Math.round(confidence * 100)}%)  
- Curah hujan sekarang: ${rain} mm/jam [${rain < 5 ? "ringan" : rain < 10 ? "sedang" : rain < 20 ? "deras" : "sangat deras"}]
- Prakiraan 2 jam ke depan: ${forecast2h} mm/jam [${forecast2h < 5 ? "ringan" : forecast2h < 15 ? "sedang" : "deras"}]
- Kelembaban: ${Math.round(humidity * 100)}%
- Peringatan resmi BMKG: ${hasAlert ? "AKTIF — " + (bmkgAlertMsg || "Waspada hujan lebat") : "Tidak ada"}
- Riwayat banjir lokasi ini: ${historicalCount} kali dalam 5 tahun terakhir

Tulis pesan untuk warga di sekitar ${floodPointName}:`;

  const response = await anthropic.messages.create({
    model: "claude-sonnet-4-20250514",
    max_tokens: 120,
    temperature: 0.3,
    system: systemPrompt,
    messages: [{ role: "user", content: userPrompt }],
  });

  return response.content[0].text.trim();
}

// Fallback LLM message (tanpa API call)
function getFallbackMessage(riskLevel, floodPointName) {
  const msgs = {
    2: [
      `🚨 Banjir mengancam ${floodPointName}! Segera naikan barang penting dan pergi ke posko BPBD.`,
      `🚨 Air berpotensi meluap di ${floodPointName}. Evakuasi segera, hubungi BPBD 0341-325985.`,
    ],
    1: [
      `⚠️ Hujan deras di ${floodPointName}. Hindari jalan rendah dan siapkan tas darurat.`,
      `⚠️ Potensi genangan di ${floodPointName}. Parkir kendaraan di tempat tinggi sekarang.`,
    ],
    0: [
      `✅ Area ${floodPointName} aman saat ini. Tetap pantau PLUVIALERT jika cuaca berubah.`,
    ],
  };
  const options = msgs[riskLevel] || msgs[0];
  return options[Math.floor(Math.random() * options.length)];
}

// Action recommendation per risk level
function getActionMessage(riskLevel, nearestBpbdName) {
  const posko = nearestBpbdName || "BPBD Malang";
  const actions = {
    2: `🚨 EVAKUASI SEGERA ke ${posko}. Hubungi BPBD: 0341-325985. Jangan lewati jalan terendam!`,
    1: `⚠️ Siaga banjir. Pantau kondisi setiap 30 menit. Siapkan tas darurat & parkir di tempat tinggi.`,
    0: `✅ Tetap pantau PLUVIALERT. Update otomatis setiap 15 menit dari BMKG.`,
  };
  return actions[riskLevel] ?? actions[0];
}

// ─── Cloud Function: assessRisk (POST) ───────────────────────────────────────
exports.assessRisk = onRequest(
  {
    cors: ["*"],
    timeoutSeconds: 30,
    memory: "256MiB",
    region: "asia-southeast1", // Singapore untuk latensi Malang
  },
  async (req, res) => {
    if (req.method === "OPTIONS") {
      res.set("Access-Control-Allow-Origin", "*");
      res.set("Access-Control-Allow-Methods", "POST");
      res.set("Access-Control-Allow-Headers", "Content-Type");
      return res.status(204).send("");
    }

    if (req.method !== "POST") {
      return res.status(405).json({ error: "Method not allowed" });
    }

    try {
      const {
        lat, lon,
        floodPointId, floodPointName,
        historicalFloodCount = 0,
        maxWaterLevelCm = 80,
        drainageCapacityM3s = 1.0,
        weather,
      } = req.body;

      // Validasi input
      if (!weather || !floodPointId || !floodPointName) {
        return res.status(400).json({ error: "Missing: weather, floodPointId, floodPointName" });
      }

      // ── 1. ML Classification ──────────────────────────────────────────────
      const features = [
        Number(weather.rainfallMmPerHour) || 0,
        Number(weather.rainfallMmNext2Hours) || 0,
        (Number(weather.humidity) || 70) / 100,
        (Number(weather.temperature) || 26) / 40,
        (Number(weather.windSpeedKmh) || 0) / 100,
        weather.hasBmkgAlert ? 1.0 : 0.0,
      ];

      const { prediction, confidence } = randomForestClassify(features);
      const riskLabels = ["safe", "warning", "danger"];
      const riskLevel = riskLabels[prediction];

      // ── 2. LLM Plain Language Engine ─────────────────────────────────────
      let llmMessage;
      try {
        llmMessage = await generatePlainLanguageAlert({
          riskLevel: prediction,
          confidence,
          floodPointName,
          rain: Number(weather.rainfallMmPerHour) || 0,
          forecast2h: Number(weather.rainfallMmNext2Hours) || 0,
          humidity: (Number(weather.humidity) || 70) / 100,
          hasAlert: Boolean(weather.hasBmkgAlert),
          bmkgAlertMsg: weather.bmkgAlertMessage || null,
          historicalCount: Number(historicalFloodCount) || 0,
          drainageCapacity: Number(drainageCapacityM3s) || 1,
        });
      } catch (llmErr) {
        console.error("LLM error, using fallback:", llmErr.message);
        llmMessage = getFallbackMessage(prediction, floodPointName);
      }

      // ── 3. Cari BPBD Terdekat ─────────────────────────────────────────────
      const bpbdPosts = [
        { name: "BPBD Kota Malang", phone: "0341-325985", lat: -7.9757, lon: 112.6321 },
        { name: "Posko Evakuasi Sukun", phone: "0341-801234", lat: -8.0087, lon: 112.6198 },
        { name: "Posko Evakuasi Blimbing", phone: "0341-478901", lat: -7.9432, lon: 112.6398 },
      ];

      let nearestBpbd = bpbdPosts[0];
      let minDist = Infinity;
      for (const post of bpbdPosts) {
        const d = Math.sqrt(
          Math.pow((post.lat - (lat || -7.98)) * 111, 2) +
          Math.pow((post.lon - (lon || 112.63)) * 111, 2)
        );
        if (d < minDist) { minDist = d; nearestBpbd = post; }
      }

      // ── 4. Build response ─────────────────────────────────────────────────
      const result = {
        floodPointId,
        floodPointName,
        riskLevel,
        confidence: Math.round(confidence * 100) / 100,
        llmMessage,
        llmAction: getActionMessage(prediction, nearestBpbd.name),
        weather: {
          rainfallMmPerHour: Number(weather.rainfallMmPerHour) || 0,
          rainfallForecast2h: Number(weather.rainfallMmNext2Hours) || 0,
          humidity: Number(weather.humidity) || 70,
          hasBmkgAlert: Boolean(weather.hasBmkgAlert),
        },
        nearestBpbdName: nearestBpbd.name,
        nearestBpbdPhone: nearestBpbd.phone,
        distanceToBpbdKm: Math.round(minDist * 10) / 10,
        generatedAt: new Date().toISOString(),
        isFromCache: false,
        mlDebug: {
          features,
          prediction,
          confidence,
        },
      };

      // ── 5. Simpan ke Firestore analytics ──────────────────────────────────
      db.collection("risk_assessments").add({
        ...result,
        mlDebug: admin.firestore.FieldValue.delete(), // jangan simpan debug ke prod
        serverTimestamp: admin.firestore.FieldValue.serverTimestamp(),
      }).catch((e) => console.warn("Firestore save failed:", e.message));

      return res.status(200).json(result);
    } catch (err) {
      console.error("assessRisk critical error:", err);
      return res.status(500).json({
        error: "Internal server error",
        message: err.message,
      });
    }
  }
);

// ─── Cloud Function: Scheduled Risk Update (tiap 15 menit) ───────────────────
exports.scheduledRiskUpdate = onSchedule(
  {
    schedule: "every 15 minutes",
    timeZone: "Asia/Jakarta",
    region: "asia-southeast1",
  },
  async (event) => {
    console.log("[PLUVIALERT] Scheduled risk update:", new Date().toISOString());

    try {
      // Ambil semua user aktif dengan FCM token
      const usersSnap = await db.collection("user_locations")
        .where("isActive", "==", true)
        .get();

      console.log(`Checking ${usersSnap.size} active users`);

      // Grup user berdasarkan area (simplified: per titik rawan terdekat)
      const highRiskUsers = [];

      for (const doc of usersSnap.docs) {
        const user = doc.data();
        if (!user.fcmToken) continue;

        // Cek risk area user dari Firestore (diisi oleh assessRisk sebelumnya)
        const latestRisk = await db.collection("risk_assessments")
          .orderBy("serverTimestamp", "desc")
          .limit(1)
          .get();

        if (!latestRisk.empty) {
          const risk = latestRisk.docs[0].data();
          if (risk.riskLevel === "danger" || risk.riskLevel === "warning") {
            highRiskUsers.push({
              token: user.fcmToken,
              riskLevel: risk.riskLevel,
              message: risk.llmMessage,
              floodPoint: risk.floodPointName,
            });
          }
        }
      }

      // Kirim FCM batch notification
      if (highRiskUsers.length > 0) {
        const messages = highRiskUsers.map((u) => ({
          token: u.token,
          notification: {
            title: u.riskLevel === "danger"
              ? "🚨 PLUVIALERT — DARURAT BANJIR"
              : "⚠️ PLUVIALERT — STATUS WASPADA",
            body: u.message,
          },
          data: {
            riskLevel: u.riskLevel,
            floodPoint: u.floodPoint,
            timestamp: new Date().toISOString(),
          },
          android: {
            priority: "high",
            notification: {
              channelId: "pluvialert_flood_warning",
              priority: "max",
              sound: "default",
            },
          },
        }));

        const batchSize = 500; // FCM max per batch
        for (let i = 0; i < messages.length; i += batchSize) {
          const batch = messages.slice(i, i + batchSize);
          await admin.messaging().sendEach(batch);
          console.log(`Sent FCM to ${batch.length} users`);
        }
      }

      console.log("[PLUVIALERT] Scheduled update complete");
    } catch (err) {
      console.error("[PLUVIALERT] Scheduled update error:", err);
    }
  }
);

// ─── Cloud Function: User Report Verification (auto-moderate) ────────────────
exports.verifyUserReport = onRequest(
  { cors: true, timeoutSeconds: 10, region: "asia-southeast1" },
  async (req, res) => {
    if (req.method !== "POST") return res.status(405).send("Method not allowed");

    const { reportId } = req.body;
    if (!reportId) return res.status(400).json({ error: "reportId required" });

    try {
      const reportRef = db.collection("user_reports").doc(reportId);
      const report = await reportRef.get();

      if (!report.exists) return res.status(404).json({ error: "Report not found" });

      // Auto-verify jika water level > 10cm (laporan serius)
      const data = report.data();
      const autoVerify = (data.waterLevelEstimateCm || 0) >= 10;

      await reportRef.update({
        isVerified: autoVerify,
        verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
        verificationMethod: autoVerify ? "auto_threshold" : "pending_manual",
      });

      return res.status(200).json({ verified: autoVerify, reportId });
    } catch (err) {
      return res.status(500).json({ error: err.message });
    }
  }
);
