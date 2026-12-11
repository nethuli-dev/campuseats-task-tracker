// Menu data service: the single place that knows where menu data comes from.
//
// Lab 11: the backend URL is read from the environment (set on Vercel):
//   VITE_API_URL=https://campuseats-api.onrender.com
// Vite bakes VITE_* variables in at BUILD time, so redeploy after changing it.
// When VITE_API_URL is not set (local dev without the API), fall back to the
// static /menu.json from Lab 02 so the app still runs.
const API = (import.meta.env.VITE_API_URL ?? "").trim().replace(/\/+$/, "");

export const MENU_URL = API ? `${API}/api/menu` : "/menu.json";

// Find one dish in the fetched list by the :id route parameter (a string).
export function findDishById(dishes, id) {
  return (dishes ?? []).find((d) => String(d.id) === String(id));
}

// Format a price in Sri Lankan rupees, e.g. 750 -> "Rs. 750".
export function formatPrice(price) {
  return `Rs. ${Number(price).toLocaleString("en-US")}`;
}
