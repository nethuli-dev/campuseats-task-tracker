import { Link } from "react-router-dom";
import { formatPrice } from "../services/menuApi";
import "./DishCard.css";

// Pure presentational component: receives one dish through props.
function DishCard({ dish }) {
  return (
    <Link
      to={`/dish/${dish.id}`}
      className={`dish-card${dish.available ? "" : " dish-card--sold-out"}`}
    >
      <div className="dish-card__top">
        <small className="pill">{dish.category}</small>
        {!dish.available && <span className="badge-sold-out">Sold out</span>}
      </div>
      <h3 className="dish-card__name">{dish.name}</h3>
      <p className="dish-card__price">{formatPrice(dish.price)}</p>
    </Link>
  );
}
export default DishCard;
