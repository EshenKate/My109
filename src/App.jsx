import { useState, useEffect } from 'react';
import { supabase } from './lib/supabase';
import AuthForm from './components/AuthForm';
import Dashboard from './pages/Dashboard';
import RecordsList from './pages/RecordsList';
import ReportItem from './pages/ReportItem';
import logo from './images/logo.png';

const VIEWS = [
  { id: 'dashboard', label: 'Dashboard' },
  { id: 'records', label: 'Records List' },
  { id: 'report', label: 'Report Item' },
];

function App() {
  const [session, setSession] = useState(null);
  const [currentView, setCurrentView] = useState('dashboard');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => {
      setSession(session);
      setLoading(false);
    });

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((_event, session) => {
      setSession(session);
    });

    return () => subscription.unsubscribe();
  }, []);

  const handleLogout = async () => {
    await supabase.auth.signOut();
    setSession(null);
    setCurrentView('dashboard');
  };

  if (loading) {
    return <p className="loading">Loading...</p>;
  }

  if (!session) {
    return <AuthForm />;
  }

  return (
    <div className="app-shell">
      <header className="app-header">
        <div className="logo1">
          <img src={logo} alt="CSU logo" className="logo" />
          <h1>CSU Lost &amp; Found</h1>
        </div>

        <div className="user-box">
          <span className="muted">{session.user.email}</span>
          <button onClick={handleLogout}>Log Out</button>
        </div>
      </header>

      <nav className="app-nav">
        {VIEWS.map((v) => (
          <button
            key={v.id}
            className={`nav-btn ${currentView === v.id ? 'active' : ''}`}
            onClick={() => setCurrentView(v.id)}
          >
            {v.label}
          </button>
        ))}
      </nav>

      <main className="card">
        {currentView === 'dashboard' && <Dashboard onNavigate={setCurrentView} />}
        {currentView === 'records' && <RecordsList userId={session.user.id} />}
        {currentView === 'report' && <ReportItem onNavigate={setCurrentView} />}
      </main>
    </div>
  );
}

export default App;
