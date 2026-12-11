import "./Spinner.css";

// Shared loading indicator (pure CSS animation).
function Spinner({ label = "Loading…" }) {
  return (
    <div className="spinner" role="status" aria-live="polite">
      <span className="spinner__ring" aria-hidden="true" />
      <span className="spinner__label">{label}</span>
    </div>
  );
}
export default Spinner;
