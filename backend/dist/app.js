"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.ensureSchema = ensureSchema;
const express_1 = __importDefault(require("express"));
const cors_1 = __importDefault(require("cors"));
const pg_1 = require("pg");
const nodemailer_1 = __importDefault(require("nodemailer"));
const app = (0, express_1.default)();
app.use((0, cors_1.default)());
app.use(express_1.default.json());
// ---------------------------------------------------------------------------
// POSTGRESQL POOL CONFIGURATION
// ---------------------------------------------------------------------------
const pool = process.env.DATABASE_URL
    ? new pg_1.Pool({
        connectionString: process.env.DATABASE_URL,
        ssl: process.env.DATABASE_SSL === 'true'
            ? { rejectUnauthorized: false }
            : undefined,
    })
    : new pg_1.Pool({
        host: process.env.PGHOST || '127.0.0.1',
        port: Number(process.env.PGPORT || 5432),
        database: process.env.PGDATABASE || 'steel_suvidha_erp',
        user: process.env.PGUSER || 'postgres',
        password: process.env.PGPASSWORD || 'Shubham7488@',
    });
pool.on('error', (err) => {
    console.error('Unexpected PostgreSQL client error:', err);
});
const otpStore = new Map();
function generateSixDigitOtp() {
    return Math.floor(100000 + Math.random() * 900000).toString();
}
async function sendOtpEmail(toEmail, otp) {
    const smtpUser = (process.env.SMTP_USER || '').trim();
    const smtpPass = (process.env.SMTP_PASS || '').replace(/\s+/g, '').trim();
    if (!smtpUser || !smtpPass) {
        console.warn(`[OTP WARNING] SMTP_USER / SMTP_PASS not set in .env. OTP for ${toEmail} is: ${otp}`);
        throw new Error('Email service not configured on server (set SMTP_USER and SMTP_PASS in backend/.env)');
    }
    const transporter = nodemailer_1.default.createTransport({
        service: 'gmail',
        auth: {
            user: smtpUser,
            pass: smtpPass,
        },
    });
    await transporter.sendMail({
        from: `"Steel Suvidha ERP" <${smtpUser}>`,
        to: toEmail,
        subject: `${otp} is your Steel Suvidha verification code`,
        text: `Your Steel Suvidha ERP One-Time Password (OTP) is ${otp}. It is valid for 10 minutes.`,
        html: `
      <div style="font-family: Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 24px; border: 1px solid #e5e7eb; border-radius: 12px;">
        <h2 style="color: #0f172a; margin-bottom: 8px;">Steel Suvidha Verification</h2>
        <p style="color: #475569; font-size: 14px;">Use the One-Time Password below to complete your verification:</p>
        <div style="margin: 20px 0; padding: 14px; background: #f1f5f9; border-radius: 8px; text-align: center; font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #1d4ed8;">
          ${otp}
        </div>
        <p style="color: #64748b; font-size: 12px;">This code expires in 10 minutes. If you did not request this, please ignore this email.</p>
      </div>
    `,
    });
}
// ---------------------------------------------------------------------------
// SCHEMA INITIALIZATION
// ---------------------------------------------------------------------------
let schemaReady = false;
async function ensureSchema() {
    if (schemaReady)
        return;
    await pool.query(`
    CREATE TABLE IF NOT EXISTS users (
      id SERIAL PRIMARY KEY,
      full_name TEXT NOT NULL,
      email TEXT UNIQUE NOT NULL,
      phone TEXT DEFAULT '',
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'Admin',
      is_active BOOLEAN NOT NULL DEFAULT TRUE,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      store_name TEXT DEFAULT 'Steel Suvidha',
      role_pin TEXT DEFAULT '1234'
    );

    CREATE TABLE IF NOT EXISTS stores (
      id SERIAL PRIMARY KEY,
      owner_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
      store_name TEXT NOT NULL,
      gstin TEXT DEFAULT '',
      contact_phone TEXT DEFAULT '',
      address TEXT DEFAULT '',
      updated_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS inventory_items (
      id SERIAL PRIMARY KEY,
      sku TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'Steel',
      unit TEXT NOT NULL DEFAULT 'MT',
      stock_qty NUMERIC(12,2) NOT NULL DEFAULT 0,
      reorder_level NUMERIC(12,2) NOT NULL DEFAULT 10,
      unit_price NUMERIC(12,2) NOT NULL DEFAULT 0,
      updated_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS orders (
      id SERIAL PRIMARY KEY,
      order_code TEXT UNIQUE NOT NULL,
      customer_name TEXT NOT NULL,
      company_name TEXT DEFAULT '',
      items_summary TEXT NOT NULL,
      total_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
      payment_mode TEXT NOT NULL DEFAULT 'Cash',
      status TEXT NOT NULL DEFAULT 'Pending',
      created_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS daybook_entries (
      id SERIAL PRIMARY KEY,
      entry_type TEXT NOT NULL, -- 'cash_received', 'sales_receivable', 'cash_paid', 'expense'
      title TEXT NOT NULL,
      amount NUMERIC(12,2) NOT NULL DEFAULT 0,
      reference_code TEXT DEFAULT '',
      created_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS staff_members (
      id SERIAL PRIMARY KEY,
      full_name TEXT NOT NULL,
      phone TEXT DEFAULT '',
      role_label TEXT NOT NULL DEFAULT 'Sales Team',
      is_active BOOLEAN NOT NULL DEFAULT TRUE,
      created_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS subscriptions (
      id SERIAL PRIMARY KEY,
      user_id INTEGER UNIQUE DEFAULT 1,
      plan_code TEXT NOT NULL DEFAULT 'none',
      plan_name TEXT NOT NULL DEFAULT 'No Active Plan',
      badge TEXT NOT NULL DEFAULT 'NOT PURCHASED',
      monthly_price_inr INTEGER NOT NULL DEFAULT 0,
      staff_panel_summary TEXT NOT NULL DEFAULT '0 Admin | 0 Sales | 0 Procurement',
      features_summary TEXT NOT NULL DEFAULT 'Select a plan below to activate your store subscription',
      admin_seats_limit INTEGER NOT NULL DEFAULT 1,
      sales_seats_limit INTEGER NOT NULL DEFAULT 0,
      procurement_seats_limit INTEGER NOT NULL DEFAULT 0,
      starts_at TIMESTAMP,
      expires_at TIMESTAMP,
      queued_plan_code TEXT,
      queued_plan_name TEXT,
      queued_price_inr INTEGER,
      queued_staff_summary TEXT,
      queued_features_summary TEXT,
      queued_starts_at TIMESTAMP,
      queued_expires_at TIMESTAMP,
      updated_at TIMESTAMP DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS subscription_invoices (
      id SERIAL PRIMARY KEY,
      invoice_code TEXT NOT NULL,
      plan_name TEXT NOT NULL,
      amount_inr INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Paid',
      payment_gateway TEXT NOT NULL DEFAULT 'Razorpay',
      razorpay_payment_id TEXT NOT NULL DEFAULT '',
      store_name TEXT NOT NULL DEFAULT 'Steel Suvidha',
      billing_period_start TIMESTAMP NOT NULL DEFAULT NOW(),
      billing_period_end TIMESTAMP NOT NULL DEFAULT (NOW() + INTERVAL '30 days'),
      created_at TIMESTAMP DEFAULT NOW()
    );
  `);
    schemaReady = true;
}
app.use(async (_req, res, next) => {
    try {
        await ensureSchema();
        next();
    }
    catch (err) {
        console.error('Database schema init error:', err);
        res.status(500).json({ error: 'Database connection or schema error' });
    }
});
// ---------------------------------------------------------------------------
// HELPERS
// ---------------------------------------------------------------------------
function mapUserRow(row) {
    return {
        id: String(row.id),
        fullName: String(row.full_name || ''),
        email: row.email ? String(row.email) : null,
        phone: row.phone ? String(row.phone) : '',
        role: String(row.role || 'Admin'),
        storeName: String(row.store_name || 'Steel Suvidha'),
        createdAt: row.created_at ? String(row.created_at) : null,
    };
}
function issueToken(userId) {
    return Buffer.from(`${userId}:${Date.now()}`).toString('base64');
}
function normalizeOrderStatus(rawStatus) {
    const s = String(rawStatus || 'Pending').trim();
    const lower = s.toLowerCase();
    if (lower.includes('dispatch') || lower.includes('deliver') || lower.includes('complet')) {
        return 'Dispatched';
    }
    if (lower.includes('process') || lower.includes('weigh') || lower.includes('prepar')) {
        return 'In Process';
    }
    return 'Pending';
}
// ---------------------------------------------------------------------------
// HEALTH ROUTES
// ---------------------------------------------------------------------------
app.get('/health', async (_req, res) => {
    try {
        await pool.query('SELECT 1');
        res.json({ ok: true, service: 'steel-suvidha-erp-backend', db: 'connected' });
    }
    catch {
        res.status(500).json({ ok: false, service: 'steel-suvidha-erp-backend', db: 'error' });
    }
});
app.get('/api/health', async (_req, res) => {
    try {
        await pool.query('SELECT 1');
        res.json({ ok: true, db: 'connected' });
    }
    catch {
        res.status(500).json({ ok: false, db: 'error' });
    }
});
// ---------------------------------------------------------------------------
// 1. AUTH & WORKSPACE ENDPOINTS
// ---------------------------------------------------------------------------
app.get('/api/auth/users', async (_req, res) => {
    try {
        const result = await pool.query(`
      SELECT id, full_name, email, phone, role, store_name, created_at
      FROM users
      ORDER BY id DESC
    `);
        res.json({
            count: result.rows.length,
            users: result.rows.map(mapUserRow),
        });
    }
    catch (err) {
        console.error('List users error:', err);
        res.status(500).json({ error: 'Failed to fetch registered users' });
    }
});
app.post('/api/auth/login', async (req, res) => {
    try {
        const { identifier, email, password } = req.body;
        const cleanId = String(identifier || email || '').trim();
        const cleanPass = String(password || '').trim();
        if (!cleanId || !cleanPass) {
            res.status(400).json({ error: 'Identifier and password are required' });
            return;
        }
        const result = await pool.query(`SELECT * FROM users
       WHERE LOWER(COALESCE(email, '')) = LOWER($1)
          OR COALESCE(phone, '') = $1
       LIMIT 1`, [cleanId]);
        if (result.rows.length === 0) {
            res.status(401).json({ error: 'Invalid credentials' });
            return;
        }
        const userRow = result.rows[0];
        if (String(userRow.password_hash) !== cleanPass) {
            res.status(401).json({ error: 'Invalid credentials' });
            return;
        }
        const user = mapUserRow(userRow);
        res.json({
            token: issueToken(user.id),
            user,
        });
    }
    catch (err) {
        console.error('Login error:', err);
        res.status(500).json({ error: 'Failed to sign in' });
    }
});
app.post('/api/auth/register', async (req, res) => {
    try {
        const { fullName, email, phone, password, role, storeName, otp } = req.body;
        const cleanName = String(fullName || '').trim();
        const cleanEmail = email ? String(email).trim().toLowerCase() : '';
        const cleanPhone = phone ? String(phone).trim() : '';
        const cleanPass = String(password || '').trim();
        const cleanRole = String(role || 'Admin').trim();
        const cleanStore = String(storeName || 'Steel Suvidha').trim();
        const cleanOtp = otp ? String(otp).trim() : '';
        if (!cleanName || !cleanEmail || !cleanPass) {
            res.status(400).json({ error: 'Full name, email, and password are required' });
            return;
        }
        if (cleanOtp) {
            const record = otpStore.get(cleanEmail);
            if (!record || Date.now() > record.expiresAt) {
                res.status(400).json({ error: 'OTP expired or not requested. Please resend OTP.' });
                return;
            }
            if (record.otp !== cleanOtp) {
                res.status(400).json({ error: 'Invalid OTP entered' });
                return;
            }
            otpStore.delete(cleanEmail);
        }
        const dup = await pool.query('SELECT id FROM users WHERE LOWER(email) = $1 LIMIT 1', [cleanEmail]);
        if (dup.rows.length > 0) {
            res.status(409).json({ error: 'Account already exists with this email' });
            return;
        }
        const inserted = await pool.query(`INSERT INTO users (full_name, email, phone, password_hash, role, store_name)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`, [cleanName, cleanEmail, cleanPhone, cleanPass, cleanRole, cleanStore]);
        const user = mapUserRow(inserted.rows[0]);
        res.status(201).json({
            token: issueToken(user.id),
            user,
        });
    }
    catch (err) {
        console.error('Register error:', err);
        const pgCode = typeof err === 'object' && err !== null && 'code' in err
            ? String(err.code || '')
            : '';
        if (pgCode === '23505') {
            res.status(409).json({ error: 'Account already exists with this email' });
            return;
        }
        res.status(500).json({ error: 'Failed to create account' });
    }
});
app.post('/api/auth/google', async (req, res) => {
    try {
        const { email, fullName, storeName } = req.body;
        const cleanEmail = String(email || 'owner@steelsuvidha.in').trim().toLowerCase();
        const cleanName = String(fullName || 'Google User').trim();
        const cleanStore = String(storeName || 'Steel Suvidha').trim();
        let result = await pool.query('SELECT * FROM users WHERE LOWER(email) = $1 LIMIT 1', [cleanEmail]);
        if (result.rows.length === 0) {
            result = await pool.query(`INSERT INTO users (full_name, email, phone, password_hash, role, store_name)
         VALUES ($1, $2, '', $3, 'Admin', $4)
         RETURNING *`, [cleanName, cleanEmail, 'google_oauth_session', cleanStore]);
        }
        const user = mapUserRow(result.rows[0]);
        res.json({
            token: issueToken(user.id),
            user,
        });
    }
    catch (err) {
        console.error('Google auth error:', err);
        res.status(500).json({ error: 'Failed Google sign-in' });
    }
});
async function handleSendOtp(req, res) {
    try {
        const target = String(req.body?.email || req.body?.identifier || req.body?.phone || '')
            .trim()
            .toLowerCase();
        if (!target || !target.includes('@')) {
            res.status(400).json({ error: 'Please enter a valid email address for OTP' });
            return;
        }
        const otp = generateSixDigitOtp();
        otpStore.set(target, {
            otp,
            expiresAt: Date.now() + 10 * 60 * 1000,
        });
        await sendOtpEmail(target, otp);
        console.log(`[OTP SENT] Sent verification code to ${target}`);
        res.json({ ok: true, message: `OTP sent to ${target}` });
    }
    catch (err) {
        console.error('Send OTP error:', err);
        const msg = err instanceof Error ? err.message : 'Failed to send OTP email';
        res.status(500).json({ error: msg });
    }
}
app.post('/api/auth/send-otp', handleSendOtp);
app.post('/api/auth/request-otp', handleSendOtp);
app.post('/api/auth/verify-otp', async (req, res) => {
    try {
        const target = String(req.body?.email || req.body?.identifier || '')
            .trim()
            .toLowerCase();
        const otp = String(req.body?.otp || '').trim();
        if (!target || !otp) {
            res.status(400).json({ error: 'Email and OTP are required' });
            return;
        }
        const record = otpStore.get(target);
        if (!record || Date.now() > record.expiresAt) {
            res.status(400).json({ error: 'OTP expired or not found. Please request a new OTP.' });
            return;
        }
        if (record.otp !== otp) {
            res.status(400).json({ error: 'Invalid OTP code' });
            return;
        }
        res.json({ ok: true, verified: true });
    }
    catch {
        res.status(500).json({ error: 'Failed to verify OTP' });
    }
});
app.post('/api/auth/reset-password', async (req, res) => {
    try {
        const { identifier, email, otp, newPassword } = req.body;
        const cleanId = String(identifier || email || '').trim().toLowerCase();
        const cleanPass = String(newPassword || '').trim();
        const cleanOtp = otp ? String(otp).trim() : '';
        if (!cleanId || !cleanPass) {
            res.status(400).json({ error: 'Identifier and new password are required' });
            return;
        }
        if (cleanOtp) {
            const record = otpStore.get(cleanId);
            if (!record || Date.now() > record.expiresAt || record.otp !== cleanOtp) {
                res.status(400).json({ error: 'Invalid or expired OTP' });
                return;
            }
            otpStore.delete(cleanId);
        }
        const updated = await pool.query(`UPDATE users
       SET password_hash = $1
       WHERE LOWER(COALESCE(email, '')) = LOWER($2)
          OR COALESCE(phone, '') = $2
       RETURNING id`, [cleanPass, cleanId]);
        if (updated.rows.length === 0) {
            res.status(404).json({ error: 'User not found' });
            return;
        }
        res.json({ ok: true, message: 'Password updated successfully' });
    }
    catch {
        res.status(500).json({ error: 'Failed to reset password' });
    }
});
app.post('/api/workspace/select-panel', async (req, res) => {
    try {
        const { panel, storeName } = req.body;
        const cleanStore = String(storeName || '').trim();
        if (cleanStore) {
            await pool.query('UPDATE users SET store_name = $1', [cleanStore]);
        }
        res.json({
            ok: true,
            panel: String(panel || 'Admin'),
            storeName: cleanStore || 'Steel Suvidha',
        });
    }
    catch {
        res.status(500).json({ error: 'Failed to select panel' });
    }
});
app.post('/api/workspace/switch-panel', async (req, res) => {
    try {
        const { panel } = req.body;
        res.json({ ok: true, panel: String(panel || 'Admin') });
    }
    catch {
        res.status(500).json({ error: 'Failed to switch panel' });
    }
});
// ---------------------------------------------------------------------------
// 2. ORDERS & SALES / PROCUREMENT ENDPOINTS
// ---------------------------------------------------------------------------
async function handleListOrders(req, res) {
    try {
        const statusFilter = req.query.status ? String(req.query.status).trim() : '';
        const searchFilter = req.query.search ? String(req.query.search).trim() : '';
        const conditions = [];
        const params = [];
        if (statusFilter && statusFilter.toLowerCase() !== 'all') {
            params.push(statusFilter);
            conditions.push(`LOWER(status) = LOWER($${params.length})`);
        }
        if (searchFilter) {
            params.push(`%${searchFilter}%`);
            conditions.push(`(order_code ILIKE $${params.length} OR customer_name ILIKE $${params.length} OR company_name ILIKE $${params.length} OR items_summary ILIKE $${params.length})`);
        }
        const whereSql = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
        const result = await pool.query(`SELECT * FROM orders ${whereSql} ORDER BY id DESC`, params);
        res.json({ orders: result.rows });
    }
    catch (err) {
        console.error('List orders error:', err);
        res.status(500).json({ error: 'Failed to load orders' });
    }
}
app.get('/api/orders', handleListOrders);
app.get('/api/sales/orders', handleListOrders);
app.get('/api/procurement/orders', handleListOrders);
app.post('/api/orders', async (req, res) => {
    const client = await pool.connect();
    try {
        const { orderCode, customerName, companyName, itemsSummary, totalAmount, paymentMode, status, } = req.body;
        const cleanCustomer = String(customerName || 'Walk-in Customer').trim();
        const cleanCompany = String(companyName || '').trim();
        const cleanItems = String(itemsSummary || 'Steel TMT Bars').trim();
        const amount = Number(totalAmount || 0);
        const mode = String(paymentMode || 'Cash').trim();
        const normalizedStatus = normalizeOrderStatus(status);
        const code = String(orderCode || '').trim() ||
            `ORD-${Math.floor(1000 + Math.random() * 9000)}`;
        await client.query('BEGIN');
        const orderInsert = await client.query(`INSERT INTO orders (order_code, customer_name, company_name, items_summary, total_amount, payment_mode, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7)
       RETURNING *`, [code, cleanCustomer, cleanCompany, cleanItems, amount, mode, normalizedStatus]);
        const entryType = mode.toLowerCase().includes('credit') || mode.toLowerCase().includes('receivable')
            ? 'sales_receivable'
            : 'cash_received';
        await client.query(`INSERT INTO daybook_entries (entry_type, title, amount, reference_code)
       VALUES ($1, $2, $3, $4)`, [entryType, `${cleanCustomer} — ${cleanItems}`, amount, code]);
        await client.query('COMMIT');
        res.status(201).json({ order: orderInsert.rows[0] });
    }
    catch (err) {
        await client.query('ROLLBACK');
        console.error('Create order error:', err);
        res.status(500).json({ error: 'Failed to create order' });
    }
    finally {
        client.release();
    }
});
app.post('/api/orders/:id/status', async (req, res) => {
    try {
        const id = Number(req.params.id);
        const normalized = normalizeOrderStatus(req.body?.status);
        const updated = await pool.query('UPDATE orders SET status = $1 WHERE id = $2 RETURNING *', [normalized, id]);
        if (updated.rows.length === 0) {
            res.status(404).json({ error: 'Order not found' });
            return;
        }
        res.json({ order: updated.rows[0] });
    }
    catch (err) {
        console.error('Update order status error:', err);
        res.status(500).json({ error: 'Failed to update order status' });
    }
});
app.delete('/api/orders/:id', async (req, res) => {
    const client = await pool.connect();
    try {
        const id = Number(req.params.id);
        await client.query('BEGIN');
        const existing = await client.query('SELECT order_code FROM orders WHERE id = $1', [id]);
        if (existing.rows.length > 0) {
            const code = String(existing.rows[0].order_code || '');
            if (code) {
                await client.query('DELETE FROM daybook_entries WHERE reference_code = $1', [code]);
            }
        }
        await client.query('DELETE FROM orders WHERE id = $1', [id]);
        await client.query('COMMIT');
        res.json({ ok: true });
    }
    catch (err) {
        await client.query('ROLLBACK');
        console.error('Delete order error:', err);
        res.status(500).json({ error: 'Failed to delete order' });
    }
    finally {
        client.release();
    }
});
// ---------------------------------------------------------------------------
// 3. INVENTORY ENDPOINTS
// ---------------------------------------------------------------------------
app.get('/api/inventory', async (_req, res) => {
    try {
        const result = await pool.query('SELECT * FROM inventory_items ORDER BY id ASC');
        res.json({ items: result.rows });
    }
    catch (err) {
        console.error('Inventory list error:', err);
        res.status(500).json({ error: 'Failed to load inventory' });
    }
});
app.post('/api/inventory', async (req, res) => {
    try {
        const { sku, name, category, unit, stockQty, reorderLevel, unitPrice } = req.body;
        const cleanName = String(name || '').trim();
        if (!cleanName) {
            res.status(400).json({ error: 'Item name is required' });
            return;
        }
        const cleanSku = String(sku || '').trim() ||
            `SKU-${Math.floor(1000 + Math.random() * 9000)}`;
        const result = await pool.query(`INSERT INTO inventory_items (sku, name, category, unit, stock_qty, reorder_level, unit_price, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, NOW())
       ON CONFLICT (sku) DO UPDATE
       SET name = EXCLUDED.name,
           category = EXCLUDED.category,
           unit = EXCLUDED.unit,
           stock_qty = EXCLUDED.stock_qty,
           reorder_level = EXCLUDED.reorder_level,
           unit_price = EXCLUDED.unit_price,
           updated_at = NOW()
       RETURNING *`, [
            cleanSku,
            cleanName,
            String(category || 'Steel').trim(),
            String(unit || 'MT').trim(),
            Number(stockQty || 0),
            Number(reorderLevel || 10),
            Number(unitPrice || 0),
        ]);
        res.status(201).json({ item: result.rows[0] });
    }
    catch (err) {
        console.error('Save inventory item error:', err);
        res.status(500).json({ error: 'Failed to save inventory item' });
    }
});
// ---------------------------------------------------------------------------
// 4. DAYBOOK ENDPOINTS
// ---------------------------------------------------------------------------
app.get('/api/daybook', async (_req, res) => {
    try {
        const entriesRes = await pool.query('SELECT * FROM daybook_entries ORDER BY id DESC');
        const totalsRes = await pool.query(`
      SELECT
        COALESCE(SUM(CASE WHEN entry_type = 'cash_received' THEN amount ELSE 0 END), 0) AS cash_received,
        COALESCE(SUM(CASE WHEN entry_type = 'sales_receivable' THEN amount ELSE 0 END), 0) AS sales_receivable,
        COALESCE(SUM(CASE WHEN entry_type = 'cash_paid' THEN amount ELSE 0 END), 0) AS cash_paid,
        COALESCE(SUM(CASE WHEN entry_type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
      FROM daybook_entries
    `);
        const t = totalsRes.rows[0] || {};
        res.json({
            entries: entriesRes.rows,
            summary: {
                cashReceived: Number(t.cash_received || 0),
                salesReceivable: Number(t.sales_receivable || 0),
                cashPaid: Number(t.cash_paid || 0),
                expenses: Number(t.expenses || 0),
            },
        });
    }
    catch (err) {
        console.error('Daybook error:', err);
        res.status(500).json({ error: 'Failed to load daybook' });
    }
});
app.post('/api/daybook', async (req, res) => {
    try {
        const { entryType, title, amount, referenceCode } = req.body;
        const cleanTitle = String(title || 'Ledger Entry').trim();
        const cleanType = String(entryType || 'cash_received').trim();
        const numericAmount = Number(amount || 0);
        const inserted = await pool.query(`INSERT INTO daybook_entries (entry_type, title, amount, reference_code)
       VALUES ($1, $2, $3, $4)
       RETURNING *`, [cleanType, cleanTitle, numericAmount, String(referenceCode || '').trim()]);
        res.status(201).json({ entry: inserted.rows[0] });
    }
    catch (err) {
        console.error('Daybook insert error:', err);
        res.status(500).json({ error: 'Failed to add daybook entry' });
    }
});
app.post('/api/daybook/danger', async (req, res) => {
    const client = await pool.connect();
    try {
        const action = String(req.body?.action || '').trim();
        await client.query('BEGIN');
        if (action === 'deleteDaybook') {
            await client.query('DELETE FROM daybook_entries');
        }
        else if (action === 'clearDaybookHistory') {
            await client.query('DELETE FROM daybook_entries');
            await client.query('DELETE FROM orders');
        }
        else if (action === 'resetAll') {
            await client.query('DELETE FROM daybook_entries');
            await client.query('DELETE FROM orders');
            await client.query('DELETE FROM inventory_items');
        }
        await client.query('COMMIT');
        res.json({ ok: true, action });
    }
    catch (err) {
        await client.query('ROLLBACK');
        console.error('Danger action error:', err);
        res.status(500).json({ error: 'Failed to execute danger action' });
    }
    finally {
        client.release();
    }
});
// ---------------------------------------------------------------------------
// 5. ADMIN OVERVIEW ENDPOINT
// ---------------------------------------------------------------------------
app.get('/api/admin/overview', async (_req, res) => {
    try {
        const ordersSummaryRes = await pool.query(`
      SELECT
        COALESCE(SUM(CASE WHEN DATE(created_at) = CURRENT_DATE THEN total_amount ELSE total_amount END), 0) AS today_sale,
        COUNT(*)::int AS order_count,
        COUNT(*) FILTER (WHERE LOWER(status) = 'pending')::int AS pending_orders,
        COUNT(*) FILTER (WHERE LOWER(status) = 'in process')::int AS in_process_orders,
        COUNT(*) FILTER (WHERE LOWER(status) = 'dispatched')::int AS dispatched_orders
      FROM orders
    `);
        const lowStockRes = await pool.query(`
      SELECT COUNT(*)::int AS low_stock_alerts
      FROM inventory_items
      WHERE stock_qty <= reorder_level
    `);
        const daybookRes = await pool.query(`
      SELECT
        COALESCE(SUM(CASE WHEN entry_type = 'cash_received' THEN amount ELSE 0 END), 0) AS cash_received,
        COALESCE(SUM(CASE WHEN entry_type = 'sales_receivable' THEN amount ELSE 0 END), 0) AS sales_receivable,
        COALESCE(SUM(CASE WHEN entry_type = 'cash_paid' THEN amount ELSE 0 END), 0) AS cash_paid,
        COALESCE(SUM(CASE WHEN entry_type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
      FROM daybook_entries
    `);
        const recentRes = await pool.query(`
      SELECT id, order_code, customer_name, status, total_amount, created_at
      FROM orders
      ORDER BY id DESC
      LIMIT 5
    `);
        const o = ordersSummaryRes.rows[0] || {};
        const d = daybookRes.rows[0] || {};
        const l = lowStockRes.rows[0] || {};
        res.json({
            todaySale: Number(o.today_sale || 0),
            orderCount: Number(o.order_count || 0),
            pendingOrders: Number(o.pending_orders || 0),
            inProcessOrders: Number(o.in_process_orders || 0),
            dispatchedOrders: Number(o.dispatched_orders || 0),
            lowStockAlerts: Number(l.low_stock_alerts || 0),
            cashReceived: Number(d.cash_received || 0),
            salesReceivable: Number(d.sales_receivable || 0),
            cashPaid: Number(d.cash_paid || 0),
            expenses: Number(d.expenses || 0),
            recentActivities: recentRes.rows,
        });
    }
    catch (err) {
        console.error('Admin overview error:', err);
        res.status(500).json({ error: 'Failed to load admin overview' });
    }
});
// ---------------------------------------------------------------------------
// 6. STAFF, BRANDING & SUBSCRIPTION ENDPOINTS
// ---------------------------------------------------------------------------
app.get('/api/admin/staff', async (_req, res) => {
    try {
        const staffRes = await pool.query('SELECT id, full_name, phone, role_label, is_active FROM staff_members ORDER BY id ASC');
        res.json({ staff: staffRes.rows });
    }
    catch {
        res.status(500).json({ error: 'Failed to load staff directory' });
    }
});
app.post('/api/admin/staff', async (req, res) => {
    try {
        const { fullName, phone = '', roleLabel = 'Sales Team' } = req.body;
        if (!fullName || !String(fullName).trim()) {
            res.status(400).json({ error: 'Full name is required' });
            return;
        }
        const ins = await pool.query(`INSERT INTO staff_members (full_name, phone, role_label, is_active)
       VALUES ($1, $2, $3, TRUE)
       RETURNING id, full_name, phone, role_label, is_active`, [String(fullName).trim(), String(phone).trim(), String(roleLabel).trim()]);
        res.status(201).json({ member: ins.rows[0] });
    }
    catch {
        res.status(500).json({ error: 'Failed to add staff member' });
    }
});
app.post('/api/admin/staff/:id', async (req, res) => {
    try {
        const id = Number(req.params.id);
        const { fullName, phone, roleLabel, isActive } = req.body;
        const upd = await pool.query(`UPDATE staff_members
       SET full_name = COALESCE(NULLIF($1, ''), full_name),
           phone = COALESCE($2, phone),
           role_label = COALESCE(NULLIF($3, ''), role_label),
           is_active = COALESCE($4, is_active)
       WHERE id = $5
       RETURNING id, full_name, phone, role_label, is_active`, [
            fullName !== undefined ? String(fullName).trim() : '',
            phone !== undefined ? String(phone).trim() : null,
            roleLabel !== undefined ? String(roleLabel).trim() : '',
            typeof isActive === 'boolean' ? isActive : null,
            id,
        ]);
        if (upd.rows.length === 0) {
            res.status(404).json({ error: 'Staff member not found' });
            return;
        }
        res.json({ member: upd.rows[0] });
    }
    catch {
        res.status(500).json({ error: 'Failed to update staff member' });
    }
});
app.delete('/api/admin/staff/:id', async (req, res) => {
    try {
        const id = Number(req.params.id);
        await pool.query('DELETE FROM staff_members WHERE id = $1', [id]);
        res.json({ ok: true });
    }
    catch {
        res.status(500).json({ error: 'Failed to delete staff member' });
    }
});
app.get('/api/admin/branding', async (_req, res) => {
    try {
        const storeRes = await pool.query('SELECT store_name, gstin, contact_phone, address FROM stores ORDER BY id DESC LIMIT 1');
        if (storeRes.rows.length > 0) {
            res.json({ branding: storeRes.rows[0] });
            return;
        }
        const userRes = await pool.query('SELECT store_name, phone FROM users ORDER BY id ASC LIMIT 1');
        res.json({
            branding: {
                store_name: userRes.rows[0]?.store_name || 'Steel Suvidha',
                gstin: '',
                contact_phone: userRes.rows[0]?.phone || '',
                address: '',
            },
        });
    }
    catch {
        res.status(500).json({ error: 'Failed to load store branding' });
    }
});
app.post('/api/admin/branding', async (req, res) => {
    const client = await pool.connect();
    try {
        const { storeName = 'Steel Suvidha', gstin = '', contactNumber = '', physicalAddress = '', } = req.body;
        const cleanStore = String(storeName).trim() || 'Steel Suvidha';
        await client.query('BEGIN');
        await client.query('UPDATE users SET store_name = $1', [cleanStore]);
        const existingStore = await client.query('SELECT id FROM stores ORDER BY id DESC LIMIT 1');
        if (existingStore.rows.length > 0) {
            await client.query(`UPDATE stores
         SET store_name = $1, gstin = $2, contact_phone = $3, address = $4, updated_at = NOW()
         WHERE id = $5`, [
                cleanStore,
                String(gstin).trim(),
                String(contactNumber).trim(),
                String(physicalAddress).trim(),
                existingStore.rows[0].id,
            ]);
        }
        else {
            await client.query(`INSERT INTO stores (store_name, gstin, contact_phone, address)
         VALUES ($1, $2, $3, $4)`, [
                cleanStore,
                String(gstin).trim(),
                String(contactNumber).trim(),
                String(physicalAddress).trim(),
            ]);
        }
        await client.query('COMMIT');
        res.json({
            ok: true,
            branding: {
                store_name: cleanStore,
                gstin: String(gstin).trim(),
                contact_phone: String(contactNumber).trim(),
                address: String(physicalAddress).trim(),
            },
        });
    }
    catch {
        await client.query('ROLLBACK');
        res.status(500).json({ error: 'Failed to save branding profile' });
    }
    finally {
        client.release();
    }
});
app.get('/api/admin/subscription', async (_req, res) => {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        const subRes = await client.query('SELECT * FROM subscriptions ORDER BY id DESC LIMIT 1');
        let sub = subRes.rows[0] || null;
        if (sub && sub.expires_at) {
            const now = new Date();
            const exp = new Date(sub.expires_at);
            if (now >= exp) {
                if (sub.queued_plan_code && sub.queued_expires_at) {
                    const qStart = sub.queued_starts_at ? new Date(sub.queued_starts_at) : now;
                    const qEnd = new Date(sub.queued_expires_at);
                    const limitsMap = {
                        basic: [1, 3, 3],
                        growth: [2, 8, 8],
                        enterprise: [5, 25, 25],
                    };
                    const [aLim, sLim, pLim] = limitsMap[String(sub.queued_plan_code).toLowerCase()] || [1, 3, 3];
                    const promoted = await client.query(`UPDATE subscriptions
             SET plan_code = $1,
                 plan_name = $2,
                 badge = 'ACTIVE',
                 monthly_price_inr = $3,
                 staff_panel_summary = $4,
                 features_summary = $5,
                 admin_seats_limit = $6,
                 sales_seats_limit = $7,
                 procurement_seats_limit = $8,
                 starts_at = $9,
                 expires_at = $10,
                 queued_plan_code = NULL,
                 queued_plan_name = NULL,
                 queued_price_inr = NULL,
                 queued_staff_summary = NULL,
                 queued_features_summary = NULL,
                 queued_starts_at = NULL,
                 queued_expires_at = NULL,
                 updated_at = NOW()
             WHERE id = $11
             RETURNING *`, [
                        sub.queued_plan_code,
                        sub.queued_plan_name,
                        sub.queued_price_inr || 0,
                        sub.queued_staff_summary || '',
                        sub.queued_features_summary || '',
                        aLim,
                        sLim,
                        pLim,
                        qStart.toISOString(),
                        qEnd.toISOString(),
                        sub.id,
                    ]);
                    sub = promoted.rows[0];
                }
                else {
                    const expired = await client.query(`UPDATE subscriptions
             SET badge = 'EXPIRED', updated_at = NOW()
             WHERE id = $1
             RETURNING *`, [sub.id]);
                    sub = expired.rows[0];
                }
            }
        }
        const invRes = await client.query('SELECT * FROM subscription_invoices ORDER BY id DESC');
        await client.query('COMMIT');
        res.json({
            subscription: sub || {
                plan_code: 'none',
                plan_name: 'No Active Plan',
                badge: 'NOT PURCHASED',
                monthly_price_inr: 0,
                staff_panel_summary: '0 Admin | 0 Sales | 0 Procurement',
                features_summary: 'Select a plan below to activate your store subscription',
                admin_seats_limit: 1,
                sales_seats_limit: 0,
                procurement_seats_limit: 0,
                starts_at: null,
                expires_at: null,
                queued_plan_code: null,
                queued_plan_name: null,
                queued_price_inr: null,
                queued_staff_summary: null,
                queued_features_summary: null,
                queued_starts_at: null,
                queued_expires_at: null,
            },
            invoices: invRes.rows,
        });
    }
    catch {
        await client.query('ROLLBACK');
        res.status(500).json({ error: 'Failed to load subscription' });
    }
    finally {
        client.release();
    }
});
app.post('/api/admin/subscription/purchase', async (req, res) => {
    const client = await pool.connect();
    try {
        const { planCode = 'basic', razorpayPaymentId = '', storeName = 'Steel Suvidha', } = req.body;
        const plans = {
            basic: {
                planName: 'Basic Plan',
                price: 1999,
                staffSummary: '1 Admin | 3 Sales | 3 Procurement',
                features: 'Live Daybook, Order Tracking, Inventory Alerts',
                adminLimit: 1,
                salesLimit: 3,
                procLimit: 3,
            },
            growth: {
                planName: 'Growth Plan',
                price: 4999,
                staffSummary: '2 Admin | 8 Sales | 8 Procurement',
                features: 'Everything in Basic + Weight Entry, CSV Exports & Support',
                adminLimit: 2,
                salesLimit: 8,
                procLimit: 8,
            },
            enterprise: {
                planName: 'Enterprise Plan',
                price: 9999,
                staffSummary: '5 Admin | 25 Sales | 25 Procurement',
                features: 'Unlimited Stores, Multi-warehouse, Dedicated Manager',
                adminLimit: 5,
                salesLimit: 25,
                procLimit: 25,
            },
        };
        const code = String(planCode).toLowerCase();
        const chosen = plans[code] || plans.basic;
        const payId = String(razorpayPaymentId).trim() ||
            `pay_rzp_${Date.now().toString().slice(-8)}`;
        const cleanStore = String(storeName).trim() || 'Steel Suvidha';
        await client.query('BEGIN');
        const existingRes = await client.query('SELECT * FROM subscriptions ORDER BY id DESC LIMIT 1');
        const current = existingRes.rows[0] || null;
        const now = new Date();
        const currentExpiry = current?.expires_at ? new Date(current.expires_at) : null;
        const hasActivePeriod = current &&
            current.plan_code !== 'none' &&
            currentExpiry &&
            currentExpiry > now;
        let periodStart;
        let periodEnd;
        let subRow;
        if (!hasActivePeriod) {
            periodStart = now;
            periodEnd = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
            await client.query('DELETE FROM subscriptions');
            const ins = await client.query(`INSERT INTO subscriptions (
          user_id, plan_code, plan_name, badge, monthly_price_inr,
          staff_panel_summary, features_summary,
          admin_seats_limit, sales_seats_limit, procurement_seats_limit,
          starts_at, expires_at, updated_at
        ) VALUES (1, $1, $2, 'ACTIVE', $3, $4, $5, $6, $7, $8, $9, $10, NOW())
        RETURNING *`, [
                code,
                chosen.planName,
                chosen.price,
                chosen.staffSummary,
                chosen.features,
                chosen.adminLimit,
                chosen.salesLimit,
                chosen.procLimit,
                periodStart.toISOString(),
                periodEnd.toISOString(),
            ]);
            subRow = ins.rows[0];
        }
        else {
            const baseQueueStart = current.queued_expires_at
                ? new Date(current.queued_expires_at)
                : currentExpiry;
            periodStart = baseQueueStart;
            periodEnd = new Date(baseQueueStart.getTime() + 30 * 24 * 60 * 60 * 1000);
            const upd = await client.query(`UPDATE subscriptions
         SET queued_plan_code = $1,
             queued_plan_name = $2,
             queued_price_inr = $3,
             queued_staff_summary = $4,
             queued_features_summary = $5,
             queued_starts_at = $6,
             queued_expires_at = $7,
             updated_at = NOW()
         WHERE id = $8
         RETURNING *`, [
                code,
                chosen.planName,
                chosen.price,
                chosen.staffSummary,
                chosen.features,
                periodStart.toISOString(),
                periodEnd.toISOString(),
                current.id,
            ]);
            subRow = upd.rows[0];
        }
        const invCode = `SS-BILL-${Math.floor(10000 + Math.random() * 90000)}`;
        await client.query(`INSERT INTO subscription_invoices (
        invoice_code, plan_name, amount_inr, status,
        payment_gateway, razorpay_payment_id, store_name,
        billing_period_start, billing_period_end
      ) VALUES ($1, $2, $3, 'Paid', 'Razorpay', $4, $5, $6, $7)`, [
            invCode,
            chosen.planName,
            chosen.price,
            payId,
            cleanStore,
            periodStart.toISOString(),
            periodEnd.toISOString(),
        ]);
        const invRes = await client.query('SELECT * FROM subscription_invoices ORDER BY id DESC');
        await client.query('COMMIT');
        res.json({
            ok: true,
            queued: Boolean(hasActivePeriod),
            subscription: subRow,
            invoices: invRes.rows,
        });
    }
    catch {
        await client.query('ROLLBACK');
        res.status(500).json({ error: 'Failed to process subscription payment' });
    }
    finally {
        client.release();
    }
});
// ---------------------------------------------------------------------------
// SERVER STARTUP (WHEN RUN DIRECTLY)
// ---------------------------------------------------------------------------
const PORT = Number(process.env.PORT || 4000);
if (require.main === module) {
    ensureSchema()
        .then(() => {
        app.listen(PORT, '0.0.0.0', () => {
            console.log(`Steel Suvidha ERP backend running on http://0.0.0.0:${PORT}`);
        });
    })
        .catch((err) => {
        console.error('Failed to start server:', err);
        process.exit(1);
    });
}
exports.default = app;
