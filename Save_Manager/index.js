import express from "express";
import pg from "pg";

const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });
const app = express();
app.use(express.json());

await pool.query(
  "CREATE TABLE IF NOT EXISTS players (id TEXT PRIMARY KEY, data JSONB NOT NULL)"
);

// Health check (no key needed)
app.get("/", (req, res) => res.send("ok"));

// Everything below requires the shared key
app.use((req, res, next) => {
  if (req.get("x-api-key") !== process.env.API_KEY) return res.sendStatus(401);
  next();
});

app.get("/player/:id", async (req, res) => {
  const r = await pool.query("SELECT data FROM players WHERE id = $1", [req.params.id]);
  if (r.rows.length === 0) return res.status(404).json({});
  res.json(r.rows[0].data);
});

app.put("/player/:id", async (req, res) => {
  await pool.query(
    "INSERT INTO players (id, data) VALUES ($1, $2) ON CONFLICT (id) DO UPDATE SET data = $2",
                   [req.params.id, req.body]
  );
  res.json({ ok: true });
});

app.listen(process.env.PORT || 3000);
