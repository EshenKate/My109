import { useEffect, useState } from 'react';
import { listItems, addClaim, listMyClaimedItemIds, updateItem, deleteItem } from '../services/rest';
import { StatusBadge } from './Dashboard';

export default function RecordsList({ userId }) {
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('all');
  const [items, setItems] = useState([]);
  const [claimedIds, setClaimedIds] = useState(new Set());
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  // Which item's claim form is open, and its message.
  const [claimingId, setClaimingId] = useState(null);
  const [claimMessage, setClaimMessage] = useState('');
  const [claimSubmitting, setClaimSubmitting] = useState(false);
  const [notice, setNotice] = useState('');

  // Which of the user's own items is being edited, and its draft values.
  const [editingId, setEditingId] = useState(null);
  const [editTitle, setEditTitle] = useState('');
  const [editDescription, setEditDescription] = useState('');
  const [editSaving, setEditSaving] = useState(false);
  const [deletingId, setDeletingId] = useState(null);

  useEffect(() => {
    listMyClaimedItemIds().then(setClaimedIds).catch(() => {});
  }, []);

  // Reload when the filters change (search waits 300ms after typing stops).
  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    const timer = setTimeout(() => {
      listItems({ status, search: query })
        .then((data) => { if (!cancelled) { setItems(data); setError(''); } })
        .catch((err) => !cancelled && setError(err.message))
        .finally(() => !cancelled && setLoading(false));
    }, 300);
    return () => { cancelled = true; clearTimeout(timer); };
  }, [query, status]);

  const openClaim = (id) => {
    setClaimingId(id);
    setClaimMessage('');
    setNotice('');
  };

  const submitClaim = async (e, itemId) => {
    e.preventDefault();
    if (claimSubmitting) return;
    setClaimSubmitting(true);
    try {
      await addClaim(itemId, claimMessage);
      setClaimedIds((prev) => new Set(prev).add(itemId));
      setClaimingId(null);
      setNotice('Claim submitted! An administrator will review it.');
    } catch (err) {
      setNotice(`Could not submit claim: ${err.message}`);
    } finally {
      setClaimSubmitting(false);
    }
  };

  const openEdit = (item) => {
    setEditingId(item.id);
    setEditTitle(item.title);
    setEditDescription(item.description);
    setClaimingId(null);
    setNotice('');
  };

  const submitEdit = async (e, itemId) => {
    e.preventDefault();
    if (editSaving) return;
    setEditSaving(true);
    try {
      const updated = await updateItem(itemId, { title: editTitle, description: editDescription });
      setItems((prev) => prev.map((it) => (it.id === itemId ? { ...it, ...updated } : it)));
      setEditingId(null);
      setNotice('Item updated.');
    } catch (err) {
      setNotice(`Could not update item: ${err.message}`);
    } finally {
      setEditSaving(false);
    }
  };

  const handleDelete = async (item) => {
    if (!window.confirm(`Delete "${item.title}"? This also removes any claims on it and cannot be undone.`)) return;
    setDeletingId(item.id);
    try {
      await deleteItem(item.id);
      setItems((prev) => prev.filter((it) => it.id !== item.id));
      setNotice('Item deleted.');
    } catch (err) {
      setNotice(`Could not delete item: ${err.message}`);
    } finally {
      setDeletingId(null);
    }
  };

  return (
    <section>
      <div className="section-head">
        <h2>Records List</h2>
      </div>

      <div className="toolbar">
        <input
          type="search"
          placeholder="Search items (e.g. umbrella, ID card)…"
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
        <select value={status} onChange={(e) => setStatus(e.target.value)}>
          <option value="all">All statuses</option>
          <option value="open">Open</option>
          <option value="claimed">Claimed</option>
          <option value="returned">Returned</option>
        </select>
      </div>

      {error && <p className="alert alert-error">{error}</p>}
      {notice && <p className="alert alert-info">{notice}</p>}

      {loading ? (
        <p className="muted">Loading items…</p>
      ) : items.length === 0 ? (
        <div className="wf-box wf-placeholder">
          <p>{query || status !== 'all' ? 'No items match your search.' : 'No items reported yet.'}</p>
        </div>
      ) : (
        <div className="item-grid">
          {items.map((item) => {
            const isMine = item.reporter_id === userId;
            const alreadyClaimed = claimedIds.has(item.id);
            return (
              <article key={item.id} className="item-card">
                <div className="wf-image">[ photo ]</div>
                <div className="item-body">
                  {editingId === item.id ? (
                    <form onSubmit={(e) => submitEdit(e, item.id)}>
                      <input
                        type="text"
                        value={editTitle}
                        onChange={(e) => setEditTitle(e.target.value)}
                        placeholder="Title"
                        required
                      />
                      <textarea
                        rows={3}
                        value={editDescription}
                        onChange={(e) => setEditDescription(e.target.value)}
                        placeholder="Description"
                        required
                      />
                      <div className="form-actions">
                        <button type="button" className="btn-secondary" onClick={() => setEditingId(null)}>
                          Cancel
                        </button>
                        <button type="submit" className="btn-primary" disabled={editSaving}>
                          {editSaving ? 'Saving…' : 'Save'}
                        </button>
                      </div>
                    </form>
                  ) : (
                    <>
                  <div className="section-head">
                    <h3>{item.title}</h3>
                    <StatusBadge status={item.status} />
                  </div>
                  <p className="muted">{item.description}</p>

                  {claimingId === item.id ? (
                    <form onSubmit={(e) => submitClaim(e, item.id)}>
                      <textarea
                        rows={3}
                        placeholder="Describe the item to prove it's yours (marks, contents, where you lost it)…"
                        value={claimMessage}
                        onChange={(e) => setClaimMessage(e.target.value)}
                        required
                      />
                      <div className="form-actions">
                        <button type="button" className="btn-secondary" onClick={() => setClaimingId(null)}>
                          Cancel
                        </button>
                        <button type="submit" className="btn-primary" disabled={claimSubmitting}>
                          {claimSubmitting ? 'Sending…' : 'Send Claim'}
                        </button>
                      </div>
                    </form>
                  ) : (
                    <div className="item-footer">
                      <small className="muted">
                        {isMine ? 'Reported by you · ' : 'Reported '}
                        {new Date(item.created_at).toLocaleDateString()}
                      </small>
                      {isMine ? (
                        <div className="form-actions" style={{ marginTop: 0 }}>
                          <button className="btn-secondary" onClick={() => openEdit(item)}>
                            Edit
                          </button>
                          <button
                            className="btn-secondary"
                            disabled={deletingId === item.id}
                            onClick={() => handleDelete(item)}
                          >
                            {deletingId === item.id ? 'Deleting…' : 'Delete'}
                          </button>
                        </div>
                      ) : (
                        <button
                          className="btn-secondary"
                          disabled={item.status !== 'open' || alreadyClaimed}
                          onClick={() => openClaim(item.id)}
                        >
                          {alreadyClaimed ? 'Claimed' : 'Claim'}
                        </button>
                      )}
                    </div>
                  )}
                    </>
                  )}
                </div>
              </article>
            );
          })}
        </div>
      )}
    </section>
  );
}
