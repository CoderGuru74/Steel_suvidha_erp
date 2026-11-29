import 'dotenv/config';
import app, { ensureSchema } from './app';

const port = Number(process.env.PORT || 4000);

ensureSchema()
  .then(() => {
    app.listen(port, '0.0.0.0', () => {
      console.log(`Steel Suvidha ERP backend running on http://0.0.0.0:${port}`);
    });
  })
  .catch((err) => {
    console.error('Failed to start server:', err);
    process.exit(1);
  });