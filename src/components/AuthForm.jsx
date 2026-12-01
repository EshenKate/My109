import { useState } from 'react';
import { supabase } from '../lib/supabase';
import logo from '../images/logo.png';

function mapAuthError(error) {
  /* Validation error mapping from Supabase to UI */
  const msg = (error?.message || '').toLowerCase();

  if (error?.status === 429 || msg.includes('rate limit')) {
    return {
      field: 'form',
      message: 'Too many sign-ups in a short time. Wait a while and try again.'
    };
  }

  if (msg.includes('already registered') || msg.includes('already been registered')) {
    return {
      field: 'email',
      message: 'This email is already registered. Please login instead.'
    };
  }

  if (msg.includes('email not confirmed')) {
    return {
      field: 'email',
      message: 'Please confirm your email first. Check your inbox or spam folder.'
    };
  }

  if (msg.includes('invalid email') || msg.includes('unable to validate email')) {
    return {
      field: 'email',
      message: 'Please enter a valid email address.'
    };
  }

  if (msg.includes('invalid login credentials')) {
    return {
      field: 'form',
      message: 'Incorrect email or password. Please try again.'
    };
  }

  if (msg.includes('password')) {
    return {
      field: 'password',
      message: 'Incorrect password.'
    };
  }

  if (msg.includes('failed to fetch') || msg.includes('network')) {
    return {
      field: 'form',
      message: 'Check your internet connection.'
    };
  }

  return {
    field: 'form',
    message: error?.message || 'Something went wrong. Please try again.'
  };
}

export default function AuthForm() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isSignUp, setIsSignUp] = useState(false);
  const [errors, setErrors] = useState({
    email: '',
    password: '',
    form: ''
  });
  const [info, setInfo] = useState('');
  const [submitting, setSubmitting] = useState(false);

  const clearMessages = () => {
    setErrors({ email: '', password: '', form: '' });
    setInfo('');
  };

  const showError = (error) => {
    const { field, message } = mapAuthError(error);
    setErrors({
      email: '',
      password: '',
      form: '',
      [field]: message
    });
  };

  const switchMode = () => {
    setIsSignUp(!isSignUp);
    clearMessages();
  };

  const handleAuth = async (e) => {
    e.preventDefault();

    if (submitting) return;

    clearMessages();

    // Check each field BEFORE calling Supabase
    const next = { email: '', password: '', form: '' };

    if (!email.trim()) {
      next.email = 'Email is required.';
    }

    if (!password) {
      next.password = 'Password is required.';
    } else if (isSignUp && password.length < 6) {
      next.password = 'Password must be at least 6 characters.';
    }

    if (next.email || next.password) {
      setErrors(next);
      return;
    }

    setSubmitting(true);

    try {
      if (isSignUp) {
        const { data, error } = await supabase.auth.signUp({
          email: email.trim(),
          password
        });

        if (error) return showError(error);

        if (data.user && data.user.identities?.length === 0) {
          return setErrors({
            email: 'This email is already registered.',
            password: '',
            form: ''
          });
        }

        if (data.session) return;

        setInfo(
          `Account created! We sent a confirmation link to ${email.trim()}. Confirm it, then log in.`
        );

        setPassword('');
        setIsSignUp(false);

      } else {
        const { error } = await supabase.auth.signInWithPassword({
          email: email.trim(),
          password
        });

        if (error) showError(error);
      }

    } catch (err) {
      showError(err);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="auth-wrap">
      <div className="card">

        <img src={logo} alt="CSU logo" className="logo" />
        <h2>{isSignUp ? 'Create an Account' : 'Login'}</h2>

        {info && (
          <p className="alert alert-info">{info}</p>
        )}

        <form onSubmit={handleAuth} noValidate>

          {/* Email input field */}
          <label className="field-label" htmlFor="email">
            Email
          </label>

          <input
            id="email"
            type="email"
            className={errors.email ? 'input-error' : ''}
            placeholder="e.g. john.doe@carsu.edu.ph"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            autoComplete="email"
          />

          {errors.email && (
            <p className="field-msg">⚠ {errors.email}</p>
          )}

          {/* Password input field */}
          <label className="field-label" htmlFor="password">
            Password
          </label>

          <input
            id="password"
            type="password"
            className={errors.password ? 'input-error' : ''}
            placeholder={isSignUp ? 'At least 6 characters' : 'Your password'}
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            autoComplete={isSignUp ? 'new-password' : 'current-password'}
          />

          {errors.password && (
            <p className="field-msg">⚠ {errors.password}</p>
          )}

          {/* Submit button */}
          <button type="submit" className="btn-primary btn-block" disabled={submitting}>
            {submitting ? 'Please wait…' : isSignUp ? 'Sign Up' : 'Log In'}
          </button>

        </form>

        {errors.form && (
          <p className="alert alert-error">⚠ {errors.form}</p>
        )}

        {/* Switches between Login and Sign Up */}
        <button type="button" className="link-btn" onClick={switchMode}>
          {isSignUp ? 'Already have an account? Log In' : 'Need an account? Sign Up'}
        </button>

      </div>
    </div>
  );
}
