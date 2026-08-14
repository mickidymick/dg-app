import { Link, NavLink, Outlet } from 'react-router-dom';
import { useAuth } from '@/auth/useAuth';
import { Button } from '@/components/ui/button';
import { cn } from '@/lib/utils';

const navItemClass = ({ isActive }: { isActive: boolean }) =>
  cn(
    'text-sm font-medium transition-colors hover:text-foreground',
    isActive ? 'text-foreground' : 'text-muted-foreground',
  );

export default function Layout() {
  const { user, role, signOut } = useAuth();

  return (
    <div className="min-h-dvh flex flex-col">
      <header className="border-b bg-card">
        <div className="container flex h-14 items-center gap-6">
          <Link to="/" className="flex items-center gap-2 font-semibold">
            <span className="inline-block h-6 w-6 rounded-full bg-primary" aria-hidden />
            <span>KDGA Dubs</span>
          </Link>
          <nav className="flex items-center gap-4">
            <NavLink to="/" end className={navItemClass}>
              Tonight
            </NavLink>
            <NavLink to="/history" className={navItemClass}>
              History
            </NavLink>
            {(role === 'organizer' || role === 'admin') && (
              <NavLink to="/organize" className={navItemClass}>
                Organize
              </NavLink>
            )}
            {role === 'admin' && (
              <NavLink to="/admin/organizers" className={navItemClass}>
                Admin
              </NavLink>
            )}
          </nav>
          <div className="ml-auto flex items-center gap-2">
            {user ? (
              <>
                <span className="hidden sm:inline text-sm text-muted-foreground">
                  {user.email}
                </span>
                <Button variant="ghost" size="sm" onClick={signOut}>
                  Sign out
                </Button>
              </>
            ) : (
              <Button asChild size="sm">
                <Link to="/signin">Sign in</Link>
              </Button>
            )}
          </div>
        </div>
      </header>

      <main className="container flex-1 py-6">
        <Outlet />
      </main>

      <footer className="border-t bg-card">
        <div className="container py-4 text-xs text-muted-foreground">
          KDGA Doubles · built for weekly play
        </div>
      </footer>
    </div>
  );
}
