import { useState } from 'react';
import { addItem } from '../services/rest';

export default function ReportItem({ onNavigate }) {
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [error, setError] = useState('');
  const [submitting, setSubmitting] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (submitting) return;
    setError('');
    setSubmitting(true);
    try {
      await addItem({ title, description });
      onNavigate('records');
    } catch (err) {
      setError(err.message);
      setSubmitting(false);
    }
  };

  return (
    <section>
      <div className="section-head">
        <h2>Report an Item</h2>
      </div>

      {error && <p className="alert alert-error">{error}</p>}

      <form onSubmit={handleSubmit} className="wf-box">
        <label className="field-label" htmlFor="title">Item name</label>
        <input
          id="title"
          placeholder="e.g. Black umbrella"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          maxLength={120}
          required
        />

        <label className="field-label" htmlFor="description">Description</label>
        <textarea
          id="description"
          rows={4}
          placeholder="Color, brand, where and when it was found…"
          value={description}
          onChange={(e) => setDescription(e.target.value)}
          required
        />

        <label className="field-label">Photo (optional)</label>
        <div className="wf-image wf-upload">[ Photo upload coming soon ]</div>

        <div className="form-actions">
          <button type="button" className="btn-secondary" onClick={() => onNavigate('records')}>
            Cancel
          </button>
          <button type="submit" className="btn-primary" disabled={submitting}>
            {submitting ? 'Submitting…' : 'Submit Report'}
          </button>
        </div>
      </form>
    </section>
  );
}
