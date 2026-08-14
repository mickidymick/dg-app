export default function PublicHome() {
  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-3xl font-semibold">Tonight</h1>
        <p className="text-muted-foreground">Live teams and ace pot balances.</p>
      </div>
      <div className="rounded-lg border bg-card p-6 text-sm text-muted-foreground">
        No event running right now. Check back when an organizer starts one.
      </div>
    </div>
  );
}
