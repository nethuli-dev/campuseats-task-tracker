// Menu data service: the single place that knows where menu data comes from.
// In Lab 02 the data is a static file served from /public/menu.json.
export const MENU_URL = "/menu.json";

// Find one dish in the fetched list by the :id route parameter (a string).
export function findDishById(dishes, id) {
  return (dishes ?? []).find((d) => String(d.id) === String(id));
}

// Format a price in Sri Lankan rupees, e.g. 750 -> "Rs. 750".
export function formatPrice(price) {
  return `Rs. ${Number(price).toLocaleString("en-US")}`;
}
