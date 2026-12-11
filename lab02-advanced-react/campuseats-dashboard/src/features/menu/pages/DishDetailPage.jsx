import { useParams, Link } from "react-router-dom";
import { useFetch } from "../hooks/useFetch";
import { MENU_URL, findDishById, formatPrice } from "../services/menuApi";
import Spinner from "../../../components/Spinner";
import "./pages.css";

function DishDetailPage() {
  const { id } = useParams(); // from /dish/:id
  const { data: dishes, isLoading, error } = useFetch(MENU_URL);
  const dish = findDishById(dishes, id);

  let body;
  if (isLoading) {
    body = <Spinner label="Loading dish…" />;
  } else if (error) {
    body = (
      <div className="alert alert--error" role="alert">
        Could not load dish: {error}
      </div>
    );
  } else if (!dish) {
    body = (
      <div className="alert alert--error" role="alert">
        Dish #{id} was not found on the menu.
      </div>
    );
  } else {
    body = (
      <article className="card detail">
        <p className="detail__meta">Showing details for dish #{id}</p>
        <h1>{dish.name}</h1>
        <div className="detail__row">
          <span className="pill">{dish.category}</span>
          <span className={dish.available ? "status status--ok" : "status status--off"}>
            {dish.available ? "Available today" : "Sold out"}
          </span>
        </div>
        <p className="detail__price">{formatPrice(dish.price)}</p>
      </article>
    );
  }

  return (
    <section className="narrow">
      <Link to="/" className="back-link">
        ← Back to menu
      </Link>
      {body}
    </section>
  );
}
export default DishDetailPage;
