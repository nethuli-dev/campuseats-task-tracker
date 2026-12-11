import { useState } from "react";
import { useDebounce } from "../hooks/useDebounce";
import { useFetch } from "../hooks/useFetch";
import { MENU_URL } from "../services/menuApi";
import MenuList from "../components/MenuList";
import SearchBar from "../components/SearchBar";
import Spinner from "../../../components/Spinner";
import "./pages.css";

function MenuPage() {
  const [query, setQuery] = useState("");
  const debounced = useDebounce(query, 400);
  const { data: dishes, isLoading, error } = useFetch(MENU_URL);

  // 1. loading
  if (isLoading) return <Spinner label="Loading menu…" />;

  // 2. error
  if (error) {
    return (
      <div className="alert alert--error" role="alert">
        <strong>Could not load menu: {error}</strong>
        <p>Check your connection and refresh the page.</p>
      </div>
    );
  }

  // 3. success → search + list (filtered on the debounced value)
  const filtered = (dishes ?? []).filter((d) =>
    d.name.toLowerCase().includes(debounced.toLowerCase()),
  );

  return (
    <section>
      <div className="page-head">
        <div>
          <h1>Today&apos;s Menu</h1>
          <p className="page-head__sub">
            {filtered.length} of {dishes?.length ?? 0} dishes
          </p>
        </div>
        <SearchBar value={query} onChange={setQuery} />
      </div>
      <MenuList dishes={filtered} />
    </section>
  );
}
export default MenuPage;
