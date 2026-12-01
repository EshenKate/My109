import { useEffect, useState } from 'react';
import { getStats } from '../services/rpc';
import { listItems } from '../services/rest';

export default function Dashboard({ onNavigate }) {
  const [stats, setStats] = useState(null);
  const [recent, setRecent] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    let cancelled = false;
    Promise.all([getStats(), listItems({ limit: 3 })])
      .then(([s, items]) => {
        if (cancelled) return;
        setStats(s);
        setRecent(items);
      })
      .catch((err) => !cancelled && setError(err.message))
      .finally(() => !cancelled && setLoading(false));
    return () => { cancelled = true; };
  }, []);

  return (
    <section>
      <div className="section-head">
        <h2>Dashboard</h2>
      </div>

      {error && <p className="alert alert-error">{error}</p>}

      <div className="stat-grid">
        <StatCard label="Total Items" value={stats?.total_items} loading={loading} />
        <StatCard label="Open" value={stats?.open_items} loading={loading} />
        <StatCard label="My Pending Claims" value={stats?.pending_claims} loading={loading} />
        <StatCard label="Returned" value={stats?.returned_items} loading={loading} />
      </div>

      <div className="wf-box">
        <div className="section-head">
          <h3>Recently Reported</h3>
          <button className="btn-secondary" onClick={() => onNavigate('records')}>
            View all
          </button>
        </div>
        {loading ? (
          <p className="muted">Loading…</p>
        ) : recent.length === 0 ? (
          <p className="muted">No items reported yet.</p>
        ) : (
          <ul className="recent-list">
            {recent.map((item) => (
              <li key={item.id}>
                <span>{item.title}</span>
                <StatusBadge status={item.status} />
              </li>
            ))}
          </ul>
        )}
      </div>

      <button className="btn-primary" onClick={() => onNavigate('report')}>
        + Report an Item
      </button>
    </section>
  );
}

function StatCard({ label, value, loading }) {
  return (
    <div className="stat-card">
      <div className="stat-value">{loading ? '…' : value ?? '–'}</div>
      <div className="stat-label">{label}</div>
    </div>
  );
}

export function StatusBadge({ status }) {
  return <span className={`badge badge-${status}`}>{status}</span>;
}
