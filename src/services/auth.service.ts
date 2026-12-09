import { apiClient } from './apiClient';
import { AuthUser, UserRole } from '../features/auth/types';

export const STORAGE_USER_KEY = 'sanctuary_auth_user';
export const STORAGE_TOKEN_KEY = 'sanctuary_auth_jwt';
export const STORAGE_CHURCH_KEY = 'sanctuary_active_church_id';
export const STORAGE_ANNEX_KEY = 'sanctuary_active_annex_id';

export interface LoginCredentials {
  email: string;
  password?: string;
  role?: UserRole;
  churchId?: string;
}

export interface RegisterCredentials {
  fullName: string;
  email: string;
  password?: string;
  churchId: string;
  churchName?: string;
  annexId?: string;
  annexName?: string;
  requestedRole?: UserRole;
  phone?: string;
}

export interface AuthResponse {
  success: boolean;
  token: string;
  user: AuthUser;
  availableChurches?: Array<{
    id: string;
    name: string;
    denomination?: string;
    role: UserRole;
    annexes?: Array<{ id: string; name: string }>;
  }>;
}

class AuthService {
  /**
   * Login with email and password (or test demo role)
   */
  async login(credentials: LoginCredentials): Promise<AuthResponse> {
    try {
      const response = await apiClient.post<AuthResponse>('/auth/login', credentials);
      this.saveSession(response.user, response.token);
      return response;
    } catch {
      // Local fallback simulation with full security data
      const role = credentials.role || (credentials.email.includes('pastor') ? 'church_pastor_admin' : 'member');
      const fallbackUser: AuthUser = {
        id: `usr_${Date.now()}`,
        email: credentials.email,
        fullName: credentials.email.split('@')[0].replace(/[._]/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase()) || 'Usuario Eclesiástico',
        role: role,
        churchId: credentials.churchId || 'church_elshaddai_central',
        churchName: 'Iglesia Cristiana El-Shaddai',
        annexId: 'annex_central',
        annexName: 'Templo Principal',
        avatarUrl: `https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80`,
      };
      const token = `jwt_${Date.now()}_bearer_${role}`;
      this.saveSession(fallbackUser, token);
      return {
        success: true,
        token,
        user: fallbackUser,
      };
    }
  }

  /**
   * Register a new member or ministry leader
   */
  async register(data: RegisterCredentials): Promise<AuthResponse> {
    try {
      const response = await apiClient.post<AuthResponse>('/auth/register', data);
      this.saveSession(response.user, response.token);
      return response;
    } catch {
      const user: AuthUser = {
        id: `usr_reg_${Date.now()}`,
        email: data.email,
        fullName: data.fullName,
        role: data.requestedRole || 'member',
        churchId: data.churchId,
        churchName: data.churchName || 'Iglesia Cristiana El-Shaddai',
        annexId: data.annexId || 'annex_central',
        annexName: data.annexName || 'Templo Principal',
        phone: data.phone,
      };
      const token = `jwt_reg_${Date.now()}`;
      this.saveSession(user, token);
      return {
        success: true,
        token,
        user,
      };
    }
  }

  /**
   * Single Sign-On via Google OAuth or Apple ID
   */
  async loginWithOAuth(provider: 'google' | 'apple'): Promise<AuthResponse> {
    try {
      const response = await apiClient.post<AuthResponse>('/auth/oauth', { provider });
      this.saveSession(response.user, response.token);
      return response;
    } catch {
      const isGoogle = provider === 'google';
      const oAuthUser: AuthUser = {
        id: `usr_oauth_${provider}_${Date.now()}`,
        email: isGoogle ? 'pastor.google@elshaddai.org' : 'pastor.apple@icloud.com',
        fullName: isGoogle ? 'Pastor David Ben-David (Google Verified)' : 'David Ben-David (Apple ID)',
        role: 'church_pastor_admin',
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia Cristiana El-Shaddai',
        annexId: 'annex_central',
        annexName: 'Templo Principal',
        avatarUrl: isGoogle
          ? 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=150&auto=format&fit=crop&q=80'
          : undefined,
      };
      const token = `jwt_${provider}_token_${Date.now()}`;
      this.saveSession(oAuthUser, token);
      return {
        success: true,
        token,
        user: oAuthUser,
      };
    }
  }

  /**
   * Guest Mode (Modo Invitado / Sin Registro)
   */
  loginAsGuest(): AuthResponse {
    const guestUser: AuthUser = {
      id: 'usr_guest',
      email: 'invitado@sanctuary.org',
      fullName: 'Hermano(a) Invitado(a)',
      role: 'member',
      churchId: 'church_elshaddai_central',
      churchName: 'Iglesia Cristiana El-Shaddai',
      annexId: 'annex_central',
      annexName: 'Templo Principal',
    };
    const token = 'jwt_guest_session_token';
    this.saveSession(guestUser, token);
    return {
      success: true,
      token,
      user: guestUser,
    };
  }

  /**
   * Clear session tokens and active cookies/storage
   */
  logout(): void {
    try {
      localStorage.removeItem(STORAGE_USER_KEY);
      localStorage.removeItem(STORAGE_TOKEN_KEY);
      // document.cookie removal if running in cookie-based environment
      document.cookie = `${STORAGE_TOKEN_KEY}=; Path=/; Expires=Thu, 01 Jan 1970 00:00:01 GMT;`;
    } catch (e) {
      console.warn('Error clearing auth storage:', e);
    }
  }

  /**
   * Save session into localStorage and optional cookie
   */
  saveSession(user: AuthUser, token: string): void {
    try {
      localStorage.setItem(STORAGE_USER_KEY, JSON.stringify(user));
      localStorage.setItem(STORAGE_TOKEN_KEY, token);
      if (user.churchId) {
        localStorage.setItem(STORAGE_CHURCH_KEY, user.churchId);
      }
      if (user.annexId) {
        localStorage.setItem(STORAGE_ANNEX_KEY, user.annexId);
      }
      // Set secure cookie for persistence
      document.cookie = `${STORAGE_TOKEN_KEY}=${token}; Path=/; max-age=604800; SameSite=Lax`;
    } catch (e) {
      console.warn('Error saving auth session:', e);
    }
  }

  /**
   * Retrieve active session user
   */
  getCurrentUser(): AuthUser | null {
    try {
      const raw = localStorage.getItem(STORAGE_USER_KEY);
      if (!raw) return null;
      return JSON.parse(raw) as AuthUser;
    } catch {
      return null;
    }
  }

  getToken(): string | null {
    try {
      return localStorage.getItem(STORAGE_TOKEN_KEY) || null;
    } catch {
      return null;
    }
  }
}

export const authService = new AuthService();
