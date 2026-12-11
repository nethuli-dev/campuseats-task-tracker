import { NavLink } from "react-router-dom";
import AppRoutes from "./routes/AppRoutes";
import "./App.css";

export default function App() {
  return (
    <div className="app">
      <header className="topbar">
        <div className="topbar__inner">
          <NavLink to="/" className="brand" aria-label="CampusEats home">
            <span className="brand__logo" aria-hidden="true">🍛</span>
            <span>
              <strong>CampusEats</strong> Dashboard
            </span>
          </NavLink>
          <nav className="nav" aria-label="Main">
            <NavLink to="/" end className="nav__link">
              Menu
            </NavLink>
            <NavLink to="/order" className="nav__link">
              Place Order
            </NavLink>
          </nav>
        </div>
      </header>

      <main className="container">
        <AppRoutes />
      </main>

      <footer className="footer">SE3090 · Lab 02 · CampusEats</footer>
    </div>
  );
}
