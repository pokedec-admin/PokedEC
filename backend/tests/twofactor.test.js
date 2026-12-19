const request = require('supertest');
const express = require('express');

const mockPool = { query: jest.fn() };
const mockSignIn = jest.fn();
const mockVerify = jest.fn();

jest.mock('../src/utils/twoFactor', () => ({
  generate2FASecret: jest.fn(),
  verify2FAToken: (...args) => mockVerify(...args)
}));

jest.mock('../src/middleware/auth', () => ({
  authenticateToken: (req, res, next) => { req.user = { id: 7 }; next(); },
  authenticateAdmin: (req, res, next) => next()
}));

jest.mock('@supabase/supabase-js', () => ({
  createClient: jest.fn(() => ({ auth: { signInWithPassword: (...a) => mockSignIn(...a) } }))
}));

const { router: authRouter } = require('../src/routes/auth');
const app = express();
app.use(express.json());
app.locals.pool = mockPool;
app.use('/api/auth', authRouter);

const session = { access_token: 'ACCESS-TOKEN-SECRET', refresh_token: 'REFRESH-TOKEN-SECRET' };
const trainer = {
  id: 7, email: 'ash@example.com', trainer_name: 'Ash',
  password: '$2b$10$hash', two_factor_enabled: true, two_factor_secret: 'TOTPSECRET'
};

const login = () => {
  mockSignIn.mockResolvedValueOnce({ data: { user: { id: 'uid', email: trainer.email }, session }, error: null });
  mockPool.query.mockResolvedValueOnce({ rows: [{ ...trainer }] });
  return request(app).post('/api/auth/login').send({ email: trainer.email, password: 'pw' });
};

describe('2FA login', () => {
  beforeEach(() => jest.clearAllMocks());

  it('does not hand out the Supabase session before the 2FA code', async () => {
    const res = await login();
    expect(res.status).toBe(200);
    expect(res.body.require_2fa).toBe(true);
    expect(res.body.preAuthToken).toMatch(/^[0-9a-f]{64}$/);
    const raw = JSON.stringify(res.body);
    expect(raw).not.toContain('ACCESS-TOKEN-SECRET');
    expect(raw).not.toContain('REFRESH-TOKEN-SECRET');
    expect(raw).not.toContain('TOTPSECRET');
  });

  it('rejects a wrong code, then gives the session once for a right code, without private fields', async () => {
    const { body } = await login();

    mockPool.query.mockResolvedValueOnce({ rows: [{ ...trainer }] });
    mockVerify.mockReturnValueOnce(false);
    const bad = await request(app).post('/api/auth/2fa/verify').send({ preAuthToken: body.preAuthToken, token: '000000' });
    expect(bad.status).toBe(401);

    mockPool.query.mockResolvedValueOnce({ rows: [{ ...trainer }] });
    mockVerify.mockReturnValueOnce(true);
    const ok = await request(app).post('/api/auth/2fa/verify').send({ preAuthToken: body.preAuthToken, token: '123456' });
    expect(ok.status).toBe(200);
    expect(ok.body.token).toBe('ACCESS-TOKEN-SECRET');
    expect(ok.body.user.password).toBeUndefined();
    expect(ok.body.user.two_factor_secret).toBeUndefined();

    // single use
    const again = await request(app).post('/api/auth/2fa/verify').send({ preAuthToken: body.preAuthToken, token: '123456' });
    expect(again.status).toBe(401);
  });

  it('rejects a forged or unknown pre-auth token', async () => {
    const res = await request(app).post('/api/auth/2fa/verify').send({ preAuthToken: 'a'.repeat(64), token: '123456' });
    expect(res.status).toBe(401);
    expect(mockPool.query).not.toHaveBeenCalled();
  });

  it('does not return private fields on /profile', async () => {
    mockPool.query.mockResolvedValueOnce({ rows: [{ ...trainer }] });
    const res = await request(app).get('/api/auth/profile');
    expect(res.status).toBe(200);
    expect(res.body.user.password).toBeUndefined();
    expect(res.body.user.two_factor_secret).toBeUndefined();
  });
});
