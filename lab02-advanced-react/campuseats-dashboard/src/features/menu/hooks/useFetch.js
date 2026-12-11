import { useState, useEffect } from "react";

// Reusable data-fetching hook: always exposes the three request states
// { data, isLoading, error }.
// `result.url` records which URL the stored data/error belongs to, so
// isLoading is derived during render (true until the current URL settles)
// instead of calling setState synchronously inside the effect.
export function useFetch(url) {
  const [result, setResult] = useState({ url: null, data: null, error: null });

  useEffect(() => {
    let active = true;
    fetch(url)
      .then((res) => {
        if (!res.ok) throw new Error("HTTP " + res.status);
        return res.json();
      })
      .then((json) => {
        if (active) setResult({ url, data: json, error: null });
      })
      .catch((err) => {
        if (active) setResult({ url, data: null, error: err.message });
      });
    return () => {
      active = false; // cleanup: ignore late responses after unmount / URL change
    };
  }, [url]);

  const isLoading = result.url !== url;
  return {
    data: isLoading ? null : result.data,
    isLoading,
    error: isLoading ? null : result.error,
  };
}
