const { createHash, randomUUID, timingSafeEqual } = require("node:crypto");
const { put, list, get } = require("@vercel/blob");

const categories = new Set(["idea","bug","favorite"]);
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const notes = "feedback/notes/";
const approvals = "feedback/approvals/";
const settings = { access: "private", contentType: "application/json" };
const grauLabel = "[Grau Academy] ";
const grauWebOrigin = "https://hookedonskooma-arch.github.io";
const messageLimit = 500;
const rateWindowMs = 10 * 60 * 1000;
const rateMax = 8;
const rateHits = new Map();

async function notifyGrau(category, message) {
  const hook = process.env.GRAU_DISCORD_WEBHOOK;
  if (!hook) return;
  const destination = new URL(hook);
  if (destination.origin !== "https://discord.com" || !destination.pathname.startsWith("/api/webhooks/")) {
    throw new Error("Invalid Grau Discord webhook configuration");
  }
  destination.searchParams.set("wait","true");
  const response = await fetch(destination,{
    method:"POST",
    headers:{"Content-Type":"application/json"},
    body:JSON.stringify({
      content:`**Grau Academy · ${category}**\n${message}\n<https://minas-world-rust.vercel.app/review.html>`,
      allowed_mentions:{parse:[]},
      flags:4
    }),
    redirect:"error",
    signal:AbortSignal.timeout(3500)
  });
  if (!response.ok) throw new Error(`Discord returned ${response.status}`);
}

function authorized(req, key) {
  const expected = process.env[key];
  const provided = req.headers.authorization || "";
  const digest = value => createHash("sha256").update(value).digest();
  return !!expected && timingSafeEqual(digest(provided),digest("Bearer "+expected));
}

function clientIp(req) {
  const forwarded = req.headers["x-forwarded-for"];
  if (typeof forwarded === "string" && forwarded.trim()) return forwarded.split(",")[0].trim();
  const real = req.headers["x-real-ip"];
  if (typeof real === "string" && real.trim()) return real.trim();
  return req.socket?.remoteAddress || "unknown";
}

function limited(req) {
  const now = Date.now();
  const key = createHash("sha256").update(clientIp(req)).digest("hex");
  const hits = (rateHits.get(key) || []).filter(time => now - time < rateWindowMs);
  if (hits.length >= rateMax) {
    rateHits.set(key, hits);
    return true;
  }
  hits.push(now);
  rateHits.set(key, hits);
  if (rateHits.size > 1000) {
    for (const [stored, times] of rateHits) {
      const recent = times.filter(time => now - time < rateWindowMs);
      if (recent.length) rateHits.set(stored, recent);
      else rateHits.delete(stored);
    }
  }
  return false;
}

async function read(path) {
  const result = await get(path,{access:"private"});
  return result?.statusCode === 200 ? new Response(result.stream).json() : null;
}

async function enumerate(prefix) {
  const results = [];
  let cursor;
  do {
    const page = await list({prefix, cursor, limit:100});
    results.push(...page.blobs);
    cursor = page.hasMore ? page.cursor : undefined;
  } while (cursor);
  return results;
}

module.exports = async function handler(req,res) {
  res.setHeader("Cache-Control","no-store");
  res.setHeader("X-Content-Type-Options","nosniff");
  const reply = (status,body) => res.status(status).json(body);
  const action = req.query.action || "submit";
  if (![ "submit", "review", "approve" ].includes(action)) return reply(404,{error:"unknown_action"});
  const method = action === "review" ? "GET" : "POST";
  if (action === "submit") {
    res.setHeader("Vary", "Origin");
    if (req.headers.origin === grauWebOrigin) {
      res.setHeader("Access-Control-Allow-Origin", grauWebOrigin);
      if (req.method === "OPTIONS" && req.headers["access-control-request-method"] === "POST") {
        res.setHeader("Access-Control-Allow-Methods", "POST");
        res.setHeader("Access-Control-Allow-Headers", "Authorization, Content-Type");
        return res.status(204).end();
      }
    }
  }
  if (req.method !== method) {
    res.setHeader("Allow", method);
    return reply(405,{error:"method_not_allowed"});
  }
  if (action !== "submit" && !authorized(req,"MINA_REVIEW_KEY")) {
    return reply(401,{error:"invalid_code"});
  }
  try {
    if (action === "submit") {
      if (limited(req)) {
        res.setHeader("Retry-After","60");
        return reply(429,{error:"too_many_notes"});
      }
      const {id, category, message} = req.body ?? {};
      if (typeof id !== "string" || !uuid.test(id) || !categories.has(category) ||
          typeof message !== "string" || !message.trim() || message.trim().length > messageLimit) {
        return reply(400,{error:"invalid_note"});
      }
      const path = notes+id.toLowerCase()+".json";
      const now = new Date().toISOString();
      const ticket = {
        id:id.toLowerCase(),
        category,
        message:message.trim(),
        createdAt:now,
        status:"new"
      };
      let created = false;
      try {
        await put(path,JSON.stringify(ticket),settings);
        created = true;
      } catch (error) {
        const old = await read(path);
        if (!old || old.category !== category || old.message !== message.trim()) throw error;
      }
      if (created && message.trim().startsWith(grauLabel)) {
        try {
          await notifyGrau(category,message.trim().slice(grauLabel.length));
        } catch {
          console.error("Grau feedback was saved, but its Discord notification failed.");
        }
      }
      return reply(201,{id, status:"new"});
    }
    if (action === "review") {
      const [entries,batches] = await Promise.all([enumerate(notes),enumerate(approvals)]);
      const approved = new Set();
      for (const batch of await Promise.all(batches.map(item=>read(item.pathname)))) {
        if (batch) for (const id of batch.ids) approved.add(id);
      }
      const records = await Promise.all(entries.map(item=>read(item.pathname)));
      return reply(200,{items:records.filter(Boolean).map(item=>({
        ...item,
        status:approved.has(item.id)?"approved":"new"
      })).sort((a,b)=>b.createdAt.localeCompare(a.createdAt))});
    }
    const ids = req.body?.ids;
    if (!Array.isArray(ids) || ids.length < 1 || ids.length > 50 ||
        ids.some(id=>typeof id!=="string" || !uuid.test(id))) return reply(400,{error:"invalid_batch"});
    const selected = [...new Set(ids.map(id=>id.toLowerCase()))];
    const found = await Promise.all(selected.map(id=>read(notes+id+".json")));
    if (found.some(item=>!item)) return reply(404,{error:"missing_note"});
    const batchId = randomUUID();
    await put(approvals+batchId+".json",JSON.stringify({ids:selected,approvedAt:new Date().toISOString()}),settings);
    return reply(200,{approved:selected.length, batchId});
  } catch {
    return reply(503,{error:"storage_unavailable"});
  }
};
