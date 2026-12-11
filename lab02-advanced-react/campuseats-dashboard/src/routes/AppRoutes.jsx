import { Routes, Route } from "react-router-dom";
import MenuPage from "../features/menu/pages/MenuPage";
import DishDetailPage from "../features/menu/pages/DishDetailPage";
import OrderPage from "../features/menu/pages/OrderPage";
import NotFound from "../components/NotFound";

// All application routes live here so App.jsx only handles the layout + nav.
export default function AppRoutes() {
  return (
    <Routes>
      <Route path="/" element={<MenuPage />} />
      <Route path="/dish/:id" element={<DishDetailPage />} />
      <Route path="/order" element={<OrderPage />} />
      <Route path="*" element={<NotFound />} />
    </Routes>
  );
}
