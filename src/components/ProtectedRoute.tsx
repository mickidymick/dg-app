import { Navigate, useLocation } from 'react-router-dom';
import type { ReactNode } from 'react';
import { useAuth, type Role } from '@/auth/useAuth';

const rank: Record<Role, number> = { public: 0, player: 1, organizer: 2, admin: 3 };

export function ProtectedRoute({ min, children }: { min: Role; children: ReactNode }) {
  const { loading, role } = useAuth();
  const location = useLocation();

  if (loading) return <div className="text-sm text-muted-foreground">Loading…</div>;

  if (rank[role] < rank[min]) {
    const to = role === 'public' ? '/signin' : '/';
    return <Navigate to={to} replace state={{ from: location }} />;
  }

  return <>{children}</>;
}
