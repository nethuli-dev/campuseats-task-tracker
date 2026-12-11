import "./Button.css";

// Shared, reusable button. `variant` = "primary" | "ghost".
function Button({ variant = "primary", className = "", ...props }) {
  return <button className={`btn btn--${variant} ${className}`.trim()} {...props} />;
}
export default Button;
