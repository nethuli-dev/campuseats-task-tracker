import DishCard from "./DishCard";
import "./MenuList.css";

// Maps an array of dishes to DishCards (with a unique key) and handles the empty case.
function MenuList({ dishes }) {
  if (!dishes.length) {
    return (
      <div className="empty-state">
        <span className="empty-state__icon" aria-hidden="true">🍽️</span>
        <p>No dishes match your search.</p>
      </div>
    );
  }
  return (
    <div className="menu-grid">
      {dishes.map((dish) => (
        <DishCard key={dish.id} dish={dish} />
      ))}
    </div>
  );
}
export default MenuList;
