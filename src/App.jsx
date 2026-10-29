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
      else alert("Sign up successful!");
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
      <div style={{ textAlign: 'center', maxWidth: '400px', margin: '0 auto', padding: '2rem' }}>
        <h2>{isSignUp ? 'Create an Account' : 'Sign In'}</h2>
        {error && <p style={{ color: 'red' }}>{error}</p>}
        <form onSubmit={handleAuth}>
          <input type="email" placeholder="Email" value={email} onChange={e => setEmail(e.target.value)} required style={{ display: 'block', width: '100%', marginBottom: '10px', padding: '10px' }}/>
          <input type="password" placeholder="Password" value={password} onChange={e => setPassword(e.target.value)} required style={{ display: 'block', width: '100%', marginBottom: '10px', padding: '10px' }}/>
          <button type="submit" style={{ width: '100%', padding: '10px' }}>{isSignUp ? 'Sign Up' : 'Log In'}</button>
        </form>
        <p style={{ marginTop: '1rem', cursor: 'pointer', color: 'blue' }} onClick={() => setIsSignUp(!isSignUp)}>
          {isSignUp ? 'Already have an account? Log In' : 'Need an account? Sign Up'}
        </p>
      </div>
    );
  }

  return (
    <div style={{ padding: '2rem', maxWidth: '800px', margin: '0 auto' }}>
      <header style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px solid #ccc', paddingBottom: '1rem' }}>
        <h1>CSU Lost & Found</h1>
        <div>
          <span style={{ marginRight: '1rem' }}>Logged in: {session.user.email}</span>
          <button onClick={handleLogout}>Log Out</button>
        </div>
      </header>
      <nav style={{ marginTop: '2rem', display: 'flex', gap: '10px' }}>
        <button onClick={() => setCurrentView('dashboard')}>Dashboard</button>
        <button onClick={() => setCurrentView('records')}>Records List</button>
        <button onClick={() => setCurrentView('integrations')}>Integrations Test</button>
      </nav>
      <main style={{ marginTop: '2rem', padding: '2rem', border: '1px solid #ccc' }}>
        {currentView === 'dashboard' && <h2>Dashboard (Coming soon)</h2>}
        {currentView === 'records' && <h2>Records List (Coming soon)</h2>}
        {currentView === 'integrations' && <h2>Integrations (Coming soon)</h2>}
      </main>
    </div>
  );
}

export default App;
