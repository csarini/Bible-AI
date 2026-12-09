import React, { createContext, useContext, useState, useEffect, useMemo, useCallback } from 'react';
import { AuthUser, UserRole, AdminModule, ROLE_METADATA } from '../types';
import { authService, STORAGE_USER_KEY, STORAGE_TOKEN_KEY } from '../../../services/auth.service';
import {
  churchService,
  STORAGE_ACTIVE_CHURCH_ID,
  STORAGE_ACTIVE_ANNEX_ID,
  AVAILABLE_CHURCHES,
  TenantChurch,
} from '../../../services/church.service';

interface AuthContextType {
  user: AuthUser | null;
  token: string | null;
  currentRole: UserRole;
  isAuthenticated: boolean;
  isGuest: boolean;
  activeChurchId: string;
  activeAnnexId: string | null;
  activeChurch: TenantChurch | null;
  availableChurches: TenantChurch[];
  isLoginModalOpen: boolean;
  isChurchSelectorOpen: boolean;
  openLoginModal: () => void;
  closeLoginModal: () => void;
  openChurchSelector: () => void;
  closeChurchSelector: () => void;
  switchRole: (role: UserRole) => void;
  switchChurch: (churchId: string, annexId?: string, churchName?: string, annexName?: string) => void;
  login: (email: string, role?: UserRole) => Promise<void>;
  loginWithOAuth: (provider: 'google' | 'apple') => Promise<void>;
  loginAsGuest: () => void;
  logout: () => void;
  hasRole: (roles: UserRole | UserRole[]) => boolean;
  canAccess: (module: AdminModule) => boolean;
}

const DEFAULT_ADMIN_USER: AuthUser = {
  id: 'usr_pastor_01',
  email: 'pastor.admin@elshaddai.org',
  fullName: 'Pastor David Ben-David',
  role: 'church_pastor_admin',
  churchId: 'church_elshaddai_central',
  churchName: 'Iglesia El-Shaddai Central',
  annexId: 'annex_central',
  annexName: 'Templo Principal',
  avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
  phone: '+1 (555) 019-2834',
};

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [user, setUser] = useState<AuthUser | null>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_USER_KEY);
      if (saved) return JSON.parse(saved);
    } catch (e) {
      console.warn('Could not parse stored auth user', e);
    }
    return DEFAULT_ADMIN_USER;
  });

  const [token, setToken] = useState<string | null>(() => {
    try {
      return localStorage.getItem(STORAGE_TOKEN_KEY) || 'mock_jwt_token_sanctuary_admin_2026';
    } catch {
      return 'mock_jwt_token_sanctuary_admin_2026';
    }
  });

  const [activeChurchId, setActiveChurchId] = useState<string>(() => {
    try {
      return localStorage.getItem(STORAGE_ACTIVE_CHURCH_ID) || user?.churchId || 'church_elshaddai_central';
    } catch {
      return 'church_elshaddai_central';
    }
  });

  const [activeAnnexId, setActiveAnnexId] = useState<string | null>(() => {
    try {
      return localStorage.getItem(STORAGE_ACTIVE_ANNEX_ID) || user?.annexId || 'annex_central';
    } catch {
      return 'annex_central';
    }
  });

  const [isLoginModalOpen, setIsLoginModalOpen] = useState(false);
  const [isChurchSelectorOpen, setIsChurchSelectorOpen] = useState(false);
  const [availableChurches] = useState<TenantChurch[]>(AVAILABLE_CHURCHES);

  // Sync session state to storage
  useEffect(() => {
    if (user) {
      authService.saveSession(user, token || 'jwt_session_token');
    }
  }, [user, token]);

  const activeChurch = useMemo(() => {
    return availableChurches.find((c) => c.id === activeChurchId) || availableChurches[0];
  }, [availableChurches, activeChurchId]);

  const switchRole = useCallback((newRole: UserRole) => {
    setUser((prev) => {
      if (!prev) return prev;
      const updated: AuthUser = {
        ...prev,
        role: newRole,
        fullName:
          newRole === 'church_pastor_admin'
            ? 'Pastor David Ben-David'
            : newRole === 'sede_leader'
            ? 'Pastor Asociado Marcos Silva (Sede Norte)'
            : newRole === 'annex_pastor_leader'
            ? 'Pastor Gabriel Morales (Anexo San Pedro)'
            : newRole === 'celula_leader'
            ? 'Hno. Roberto Carrizo (Líder Célula Betel)'
            : newRole === 'membership_manager'
            ? 'Hermana Raquel Soto (Membresías)'
            : newRole === 'food_court_manager'
            ? 'Hno. Daniel Peña (Encargado Kiosko)'
            : newRole === 'event_coordinator'
            ? 'Hna. Sofía Valenzuela (Eventos)'
            : newRole === 'media_announcer'
            ? 'Hno. Gabriel Cruz (Medios)'
            : 'Miembro Activo El-Shaddai',
      };
      return updated;
    });
  }, []);

  const switchChurch = useCallback((churchId: string, annexId?: string, churchName?: string, annexName?: string) => {
    setActiveChurchId(churchId);
    churchService.setActiveChurch(churchId, annexId);

    if (annexId !== undefined) {
      setActiveAnnexId(annexId);
    }

    setUser((prev) => {
      if (!prev) return prev;
      const foundChurch = availableChurches.find((c) => c.id === churchId);
      return {
        ...prev,
        churchId,
        churchName: churchName || foundChurch?.name || prev.churchName,
        annexId: annexId || prev.annexId,
        annexName: annexName || (annexId ? 'Anexo Seleccionado' : prev.annexName),
      };
    });
  }, [availableChurches]);

  const login = useCallback(async (email: string, role: UserRole = 'church_pastor_admin') => {
    const res = await authService.login({ email, role, churchId: activeChurchId });
    setUser(res.user);
    setToken(res.token);
    setIsLoginModalOpen(false);
  }, [activeChurchId]);

  const loginWithOAuth = useCallback(async (provider: 'google' | 'apple') => {
    const res = await authService.loginWithOAuth(provider);
    setUser(res.user);
    setToken(res.token);
    setIsLoginModalOpen(false);
  }, []);

  const loginAsGuest = useCallback(() => {
    const res = authService.loginAsGuest();
    setUser(res.user);
    setToken(null);
    setIsLoginModalOpen(false);
  }, []);

  const logout = useCallback(() => {
    authService.logout();
    setUser({
      id: 'usr_guest',
      email: 'invitado@sanctuary.org',
      fullName: 'Hermano(a) Invitado(a)',
      role: 'member',
      churchId: activeChurchId,
      churchName: activeChurch.name,
      annexId: 'annex_central',
      annexName: 'Templo Principal',
    });
    setToken(null);
  }, [activeChurchId, activeChurch]);

  const hasRole = useCallback((roles: UserRole | UserRole[]): boolean => {
    if (!user) return false;
    const currentRole = user.role;
    if (Array.isArray(roles)) {
      return roles.includes(currentRole);
    }
    return currentRole === roles;
  }, [user]);

  const canAccess = useCallback((module: AdminModule): boolean => {
    if (!user) return false;
    const roleMeta = ROLE_METADATA[user.role];
    if (!roleMeta) return false;
    return roleMeta.allowedModules.includes(module);
  }, [user]);

  const isGuest = !token || user?.id === 'usr_guest' || user?.email === 'invitado@sanctuary.org';

  const value = useMemo(
    () => ({
      user,
      token,
      currentRole: user?.role || 'member',
      isAuthenticated: !!user && !!token && !isGuest,
      isGuest,
      activeChurchId,
      activeAnnexId,
      activeChurch,
      availableChurches,
      isLoginModalOpen,
      isChurchSelectorOpen,
      openLoginModal: () => setIsLoginModalOpen(true),
      closeLoginModal: () => setIsLoginModalOpen(false),
      openChurchSelector: () => setIsChurchSelectorOpen(true),
      closeChurchSelector: () => setIsChurchSelectorOpen(false),
      switchRole,
      switchChurch,
      login,
      loginWithOAuth,
      loginAsGuest,
      logout,
      hasRole,
      canAccess,
    }),
    [
      user,
      token,
      isGuest,
      activeChurchId,
      activeAnnexId,
      activeChurch,
      availableChurches,
      isLoginModalOpen,
      isChurchSelectorOpen,
      switchRole,
      switchChurch,
      login,
      loginWithOAuth,
      loginAsGuest,
      logout,
      hasRole,
      canAccess,
    ]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuth = (): AuthContextType => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};
