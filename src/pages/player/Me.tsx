import { useAuth } from '@/auth/useAuth';

export default function Me() {
  const { user } = useAuth();
  return (
    <div className="space-y-2">
      <h1 className="text-2xl font-semibold">Profile</h1>
      <p className="text-sm text-muted-foreground">Signed in as {user?.email ?? 'unknown'}</p>
    </div>
  );
}
