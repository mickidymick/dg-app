import { Route, Routes } from 'react-router-dom';
import { AuthProvider } from '@/auth/AuthProvider';
import Layout from '@/components/Layout';
import { ProtectedRoute } from '@/components/ProtectedRoute';
import PublicHome from '@/pages/PublicHome';
import History from '@/pages/History';
import SignIn from '@/pages/SignIn';
import NotFound from '@/pages/NotFound';
import PlayerSignup from '@/pages/player/Signup';
import Me from '@/pages/player/Me';
import OrganizerDashboard from '@/pages/organizer/Dashboard';
import Courses from '@/pages/organizer/Courses';
import AdminOrganizers from '@/pages/admin/Organizers';

export default function App() {
  return (
    <AuthProvider>
      <Routes>
        <Route element={<Layout />}>
          {/* Public */}
          <Route index element={<PublicHome />} />
          <Route path="history" element={<History />} />
          <Route path="signin" element={<SignIn />} />

          {/* Player */}
          <Route
            path="signup"
            element={
              <ProtectedRoute min="player">
                <PlayerSignup />
              </ProtectedRoute>
            }
          />
          <Route
            path="me"
            element={
              <ProtectedRoute min="player">
                <Me />
              </ProtectedRoute>
            }
          />

          {/* Organizer */}
          <Route
            path="organize"
            element={
              <ProtectedRoute min="organizer">
                <OrganizerDashboard />
              </ProtectedRoute>
            }
          />
          <Route
            path="organize/courses"
            element={
              <ProtectedRoute min="organizer">
                <Courses />
              </ProtectedRoute>
            }
          />

          {/* Admin */}
          <Route
            path="admin/organizers"
            element={
              <ProtectedRoute min="admin">
                <AdminOrganizers />
              </ProtectedRoute>
            }
          />

          <Route path="*" element={<NotFound />} />
        </Route>
      </Routes>
    </AuthProvider>
  );
}
