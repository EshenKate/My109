import { useState, useEffect } from 'react';
import { supabase } from './lib/supabase';

function App() {
  const [session, setSession] = useState(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isSignUp, setIsSignUp] = useState(false);
  const [error, setError] = useState('');
  const [currentView, setCurrentView] = useState('dashboard');

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => setSession(session));
  }, []);

  const handleAuth = async (e) => {
    e.preventDefault();
    setError('');
    if (isSignUp) {
      const { error } = await supabase.auth.signUp({ email, password });
      if (error) setError(error.message);
      else alert("Sign up successful! Check email (or disable Confirm Email in Supabase).");
    } else {
      const { error } = await supabase.auth.signInWithPassword({ email, password });
      if (error) setError(error.message);
    }
  };

  const handleLogout = async () => {
    await supabase.auth.signOut();
    setSession(null);
  };

  if (!session) {
    return (
      <div style={{ textAlign: 'center', maxWidth: '400px', margin: '0 auto' }}>
        <h2>{isSignUp ? 'Create an Account' : 'Sign In'}</h2>
        {error && <p style={{ color: '#ff4d4d' }}>{error}</p>}
        <form onSubmit={handleAuth}>
          <input type="email" placeholder="Email" value={email} onChange={e => setEmail(e.target.value)} required />
          <input type="password" placeholder="Password" value={password} onChange={e => setPassword(e.target.value)} required />
          <button type="submit" style={{ width: '100%', background: '#646cff' }}>{isSignUp ? 'Sign Up' : 'Log In'}</button>
        </form>
        <p style={{ marginTop: '1rem', cursor: 'pointer', color: '#646cff' }} onClick={() => setIsSignUp(!isSignUp)}>
          {isSignUp ? 'Already have an account? Log In' : 'Need an account? Sign Up'}
        </p>
      </div>
    );
  }

  return (
    <div>
      <header style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderBottom: '1px solid #333', paddingBottom: '1rem' }}>
        <h1 style={{ margin: 0 }}>CSU Lost & Found</h1>
        <div>
          <span style={{ marginRight: '1rem', fontSize: '0.9rem', color: '#aaa' }}>Logged in: {session.user.email}</span>
          <button onClick={handleLogout} style={{ background: '#ff4d4d', border: 'none' }}>Log Out</button>
        </div>
      </header>

      <nav style={{ marginTop: '2rem' }}>
        <button className={`nav-btn ${currentView === 'dashboard' ? 'active' : ''}`} onClick={() => setCurrentView('dashboard')}>Dashboard</button>
        <button className={`nav-btn ${currentView === 'records' ? 'active' : ''}`} onClick={() => setCurrentView('records')}>Records List</button>
        <button className={`nav-btn ${currentView === 'integrations' ? 'active' : ''}`} onClick={() => setCurrentView('integrations')}>Integrations Test</button>
      </nav>

      <main className="card">
        {currentView === 'dashboard' && (
          <div>
            <h2>Dashboard</h2>
            <p>Coming soon: Stats and recent activity.</p>
          </div>
        )}
        {currentView === 'records' && (
          <div>
            <h2>Records List</h2>
            <p>Coming soon: A list of all lost and found items.</p>
          </div>
        )}
        {currentView === 'integrations' && (
          <div>
            <h2>Integration Test Page</h2>
            <p>Coming soon: Buttons to test REST, RPC, GraphQL, and Webhooks.</p>
          </div>
        )}
      </main>
    </div>
  );
}

export default App;