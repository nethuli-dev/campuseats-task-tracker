import { Link } from "react-router-dom";
import "./NotFound.css";

// Shown for any unknown URL (the "*" route).
function NotFound() {
  return (
    <section className="not-found">
      <p className="not-found__code">404</p>
      <h1>404 — Page not found</h1>
      <p className="not-found__text">
        This plate is empty. The page you are looking for is not on the menu.
      </p>
      <Link to="/" className="not-found__link">
        ← Back to menu
      </Link>
    </section>
  );
}
export default NotFound;
