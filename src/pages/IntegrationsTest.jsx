import { useState } from 'react';
import { listItems } from '../services/rest';
import { getStats } from '../services/rpc';
import { getGraphQLItems } from '../services/graphql';
import { testWebhook } from '../services/webhook';
import { testThirdPartyAPI } from '../services/thirdparty';

export default function IntegrationsTest() {
  const [logs, setLogs] = useState([]);

  const runTest = async (name, fn) => {
    try {
      const res = await fn();
      setLogs(prev => [`✅ ${name} SUCCESS: ${JSON.stringify(res).substring(0, 50)}...`, ...prev]);
    } catch (err) {
      setLogs(prev => [`❌ ${name} FAILED: ${err.message}`, ...prev]);
    }
  };

  return (
    <div className="glass" style={{ maxWidth: '800px', margin: '0 auto', padding: '2rem' }}>
      <h2 style={{ marginBottom: '1.5rem' }}>API Integration Test Page</h2>
      <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
        {[
          { name: 'REST API', fn: listItems },
          { name: 'RPC (Stats)', fn: getStats },
          { name: 'GraphQL', fn: getGraphQLItems },
          { name: 'Webhook', fn: testWebhook },
          { name: '3rd-Party API', fn: testThirdPartyAPI }
        ].map((test, i) => (
          <div key={i} style={{ display: 'flex', justifyContent: 'space-between', background: 'rgba(0,0,0,0.2)', padding: '1rem', borderRadius: '8px' }}>
            <span><strong>{i + 1}. {test.name}</strong></span>
            <button className="btn btn-primary btn-sm" onClick={() => runTest(test.name, test.fn)}>Run</button>
          </div>
        ))}
      </div>
      <div className="console-logs">
        {logs.map((log, i) => <div key={i}>{log}</div>)}
      </div>
    </div>
  );
}