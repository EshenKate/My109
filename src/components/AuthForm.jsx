import { useState } from 'react';
import { supabase } from '../lib/supabase';
import { friendly } from '../lib/errors';
import logo from '../images/logo.png';

const EMAIL_RE = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$/;
const SPECIAL_RE = /[^A-Za-z0-9\s]/;

// Throwaway inbox services: an account made with these can't be trusted.
const DISPOSABLE_DOMAINS = new Set([
  'mailinator.com', 'guerrillamail.com', 'guerrillamail.net', 'sharklasers.com',
  '10minutemail.com', 'tempmail.com', 'temp-mail.org', 'tempmail.net', 'yopmail.com',
  'trashmail.com', 'getnada.com', 'dispostable.com', 'maildrop.cc', 'throwawaymail.com',
  'fakeinbox.com', 'mintemail.com', 'mohmal.com', 'emailondeck.com', 'tempail.com',
]);

function validateEmail(value) {
  const v = value.trim();
  if (!v) return 'Enter your email address.';
  if (!EMAIL_RE.test(v) || v.includes('..')) return 'Enter a valid email address.';
  const domain = v.split('@')[1].toLowerCase();
  if (DISPOSABLE_DOMAINS.has(domain)) return 'Temporary email addresses are not allowed. Use your real email.';
  return '';
}

function validatePassword(value, isSignUp) {
  if (!value) return 'Enter your password.';
  if (!isSignUp) return '';
  if (value.length < 8) return 'Password must be at least 8 characters.';
  if (!SPECIAL_RE.test(value)) return 'Password must include at least one special character (e.g. ! @ # $ %).';
  return '';
}

// Supabase auth errors are user-readable; the generic mapper hid them.
function authMessage(err) {
  const m = String(err?.message || '').toLowerCase();
  if (m.includes('not authorized')) return 'This email cannot receive sign-up emails yet. Please contact the admin.';
  if (m.includes('rate limit')) return 'Too many sign-up attempts. Please wait a while and try again.';
  if (m.includes('error sending') || m.includes('confirmation email')) return 'We could not send the confirmation email. Please try again later.';
  if (m.includes('invalid login credentials')) return 'Wrong email or password.';
  if (m.includes('email not confirmed')) return 'Please confirm your email first. Check your inbox (and spam folder).';
  if (m.includes('invalid') && m.includes('email')) return 'This email address was rejected. Please use another one.';
  if (m.includes('password')) return err.message;
  return friendly(err);
}

export default function AuthForm({ onAuthenticated }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isSignUp, setIsSignUp] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [touched, setTouched] = useState({});
  const [submitted, setSubmitted] = useState(false);
  const [formError, setFormError] = useState('');
  const [successMessage, setSuccessMessage] = useState('');
  const [emailErrorOverride, setEmailErrorOverride] = useState('');

  const emailError = emailErrorOverride || ((touched.email || submitted) ? validateEmail(email) : '');
  const passwordError = (touched.password || submitted) ? validatePassword(password, isSignUp) : '';

  const handleAuth = async (e) => {
    e.preventDefault();
    setSubmitted(true);
    setFormError('');
    setSuccessMessage('');

    if (validateEmail(email) || validatePassword(password, isSignUp)) {
      return;
    }

    setBusy(true);
    try {
      if (isSignUp) {
        const { data, error } = await supabase.auth.signUp({
          email: email.trim(),
          password,
          options: { emailRedirectTo: window.location.origin },
        });
        if (error) throw error;
        if (data.user?.identities?.length === 0) {
          setEmailErrorOverride('An account with this email already exists.');
          return;
        }
        setSuccessMessage(data.session
          ? 'Account created. Please log in.'
          : 'Account created. Check your email and click the confirmation link before logging in.');        setIsSignUp(false);
        setPassword('');
        setTouched({});
        setSubmitted(false);
        setEmailErrorOverride('');
      } else {
        const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
        if (error) throw error;
        if (onAuthenticated) onAuthenticated();
      }
    } catch (err) {
      console.error(err);
      if (isSignUp && /already (registered|exists)|user already/i.test(err.message || '')) {
        setEmailErrorOverride('An account with this email already exists.');
      } else {
        setFormError(authMessage(err));
      }
    } finally {
      setBusy(false);
    }
  };

  return (
    <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh', padding: '1rem' }}>
      <div className="glass" style={{ width: '100%', maxWidth: '400px', padding: '2.5rem', textAlign: 'center' }}>

        <img src={logo} alt="CSU Logo" style={{ height: '80px', marginBottom: '1rem', objectFit: 'contain' }} />

        <h2 style={{ marginBottom: '1.5rem' }}>{isSignUp ? 'Create Account' : 'Welcome Back'}</h2>

        <form onSubmit={handleAuth} noValidate>
          <div className="form-group">
            <label htmlFor="auth-email">Email Address</label>
            <input
              id="auth-email"
              type="email"
              placeholder="you@example.com"
              value={email}
              onChange={e => { setEmail(e.target.value); setEmailErrorOverride(''); setFormError(''); }}
              onBlur={() => setTouched(t => ({ ...t, email: true }))}
              aria-invalid={Boolean(emailError)}
              aria-describedby={emailError ? 'auth-email-error' : undefined}
              className={emailError ? 'input-invalid' : ''}
            />
            {emailError && <p className="field-error" id="auth-email-error">{emailError}</p>}
          </div>

          <div className="form-group" style={{ textAlign: 'left' }}>
            <label htmlFor="auth-password">Password</label>
            <div style={{ position: 'relative' }}>
              <input
                id="auth-password"
                type={showPassword ? 'text' : 'password'}
                placeholder=""
                value={password}
                onChange={e => { setPassword(e.target.value); setTouched(t => ({ ...t, password: true })); setFormError(''); }}
                onBlur={() => setTouched(t => ({ ...t, password: true }))}
                aria-invalid={Boolean(passwordError)}
                aria-describedby={passwordError ? 'auth-password-error' : undefined}
                className={passwordError ? 'input-invalid' : ''}
                style={{ paddingRight: '3rem' }}
              />
              <button
                type="button"
                onClick={() => setShowPassword(!showPassword)}
                style={{
                  position: 'absolute',
                  right: '10px',
                  top: '50%',
                  transform: 'translateY(-50%)',
                  background: 'none',
                  border: 'none',
                  cursor: 'pointer',
                  color: 'var(--csu-gold)',
                  fontSize: '0.85rem',
                  fontWeight: 'bold'
                }}
              >
                {showPassword ? 'Hide' : 'Show'}
              </button>
            </div>
            {passwordError && <p className="field-error" id="auth-password-error">{passwordError}</p>}
            {isSignUp && !passwordError && <p className="field-hint">Use at least 8 characters, including a special character (e.g. ! @ # $ %).</p>}
          </div>

          {formError && <p className="auth-message auth-message-error" role="alert">{formError}</p>}
          {successMessage && <p className="auth-message auth-message-success" role="status">{successMessage}</p>}

          <button type="submit" className="btn btn-primary" style={{ width: '100%', marginTop: '1rem' }} disabled={busy}>
            {busy ? 'Please wait...' : isSignUp ? 'Sign Up' : 'Log In'}
          </button>
        </form>

        <p
          style={{ cursor: 'pointer', color: 'var(--text-muted)', marginTop: '1.5rem', fontSize: '0.9rem' }}
          onClick={() => {
            setIsSignUp(!isSignUp);
            setTouched({});
            setSubmitted(false);
            setFormError('');
            setSuccessMessage('');
            setEmailErrorOverride('');
          }}
        >
          {isSignUp ? 'Already have an account? Log In' : 'Need an account? Sign Up'}
        </p>
      </div>
    </div>
  );
}