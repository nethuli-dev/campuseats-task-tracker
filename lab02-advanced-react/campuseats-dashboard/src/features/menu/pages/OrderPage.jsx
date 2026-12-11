import { useState } from "react";
import { Link } from "react-router-dom";
import Button from "../../../components/Button";
import "./pages.css";

function OrderPage() {
  const [form, setForm] = useState({ name: "", email: "", qty: 1 });
  const [errors, setErrors] = useState({});
  const [done, setDone] = useState(false);

  // Returns an object of per-field error messages (empty object = valid).
  function validate(v) {
    const e = {};
    if (v.name.trim().length < 2) e.name = "Name too short";
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v.email)) e.email = "Enter a valid email";
    if (Number(v.qty) < 1) e.qty = "Qty must be ≥ 1";
    return e;
  }

  function handleChange(e) {
    setForm({ ...form, [e.target.name]: e.target.value });
  }

  function handleSubmit(e) {
    e.preventDefault();
    const found = validate(form);
    setErrors(found);
    if (Object.keys(found).length === 0) setDone(true); // blocked while errors exist
  }

  if (done) {
    return (
      <section className="narrow">
        <div className="alert alert--success" role="status">
          <strong>Thanks, {form.name}! Order received.</strong>
          <p>
            {form.qty} item(s) · confirmation will be sent to {form.email}
          </p>
        </div>
        <Link to="/" className="back-link">
          ← Back to menu
        </Link>
      </section>
    );
  }

  return (
    <section className="narrow">
      <form className="card form" onSubmit={handleSubmit} noValidate>
        <h1>Place an order</h1>
        <p className="form__sub">Fill in your details and we will get cooking.</p>

        <div className={`field${errors.name ? " field--error" : ""}`}>
          <label htmlFor="name">Name</label>
          <input
            id="name"
            name="name"
            value={form.name}
            onChange={handleChange}
            placeholder="e.g. Nimal Perera"
            aria-invalid={Boolean(errors.name)}
          />
          {errors.name && <span className="field__error">{errors.name}</span>}
        </div>

        <div className={`field${errors.email ? " field--error" : ""}`}>
          <label htmlFor="email">Email</label>
          <input
            id="email"
            name="email"
            type="email"
            value={form.email}
            onChange={handleChange}
            placeholder="you@my.sliit.lk"
            aria-invalid={Boolean(errors.email)}
          />
          {errors.email && <span className="field__error">{errors.email}</span>}
        </div>

        <div className={`field${errors.qty ? " field--error" : ""}`}>
          <label htmlFor="qty">Quantity</label>
          <input
            id="qty"
            name="qty"
            type="number"
            value={form.qty}
            onChange={handleChange}
            aria-invalid={Boolean(errors.qty)}
          />
          {errors.qty && <span className="field__error">{errors.qty}</span>}
        </div>

        <Button type="submit" className="form__submit">
          Place order
        </Button>
      </form>
    </section>
  );
}
export default OrderPage;
