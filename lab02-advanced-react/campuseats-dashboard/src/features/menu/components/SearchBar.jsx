import "./SearchBar.css";

// Controlled search input: the value always comes from the parent's state.
function SearchBar({ value, onChange }) {
  return (
    <label className="search">
      <span className="visually-hidden">Search dishes</span>
      <svg className="search__icon" viewBox="0 0 24 24" aria-hidden="true">
        <circle cx="11" cy="11" r="7" fill="none" stroke="currentColor" strokeWidth="2" />
        <path d="m20 20-3.5-3.5" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
      </svg>
      <input
        type="search"
        className="search__input"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder="Search dishes..."
      />
    </label>
  );
}
export default SearchBar;
