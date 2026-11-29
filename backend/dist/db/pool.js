"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.pool = void 0;
const pg_1 = require("pg");
const dotenv_1 = __importDefault(require("dotenv"));
dotenv_1.default.config();
const connectionString = process.env.DATABASE_URL;
if (!connectionString) {
    throw new Error('DATABASE_URL is missing in environment variables.');
}
const useSsl = connectionString.includes('supabase.co') ||
    connectionString.includes('sslmode=require');
exports.pool = new pg_1.Pool({
    connectionString,
    ssl: useSsl ? { rejectUnauthorized: false } : undefined,
});
