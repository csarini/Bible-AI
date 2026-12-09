import React, { useState } from 'react';
import {
  X,
  Lock,
  Mail,
  User,
  ShieldCheck,
  Sparkles,
  ArrowRight,
  Eye,
  EyeOff,
  Building,
  CheckCircle2,
  AlertCircle,
  Loader2,
} from 'lucide-react';
import { useAuth } from './context/AuthContext';
import { UserRole, ROLE_METADATA } from './types';
import { ChurchLogo } from '../../components/ChurchLogo';

interface LoginViewProps {
  isOpen?: boolean;
  onClose?: () => void;
  onSuccess?: () => void;
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
  isModal?: boolean;
}

export const LoginView: React.FC<LoginViewProps> = ({
  isOpen = true,
  onClose,
  onSuccess,
  onToast,
  currentTheme = 'light',
  isModal = true,
}) => {
  const {
    login,
    loginWithOAuth,
    loginAsGuest,
    availableChurches,
    activeChurchId,
  } = useAuth();

  const [mode, setMode] = useState<'login' | 'register'>('login');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [fullName, setFullName] = useState('');
  const [selectedChurchId, setSelectedChurchId] = useState(activeChurchId);
  const [selectedRole, setSelectedRole] = useState<UserRole>('church_pastor_admin');
  const [showPassword, setShowPassword] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (isModal && !isOpen) return null;

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  const handleEmailSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (!email) {
      setError('Por favor ingresa un correo electrónico válido');
      return;
    }
    if (mode === 'register' && !fullName) {
      setError('Por favor ingresa tu nombre completo');
      return;
    }

    setIsLoading(true);
    try {
      await login(email, selectedRole);
      onToast?.(
        mode === 'login'
          ? `¡Bienvenido de vuelta a ${availableChurches.find(c => c.id === selectedChurchId)?.name || 'Digital Sanctuary'}!`
          : `¡Cuenta registrada con éxito en el sistema eclesiástico!`
      );
      onSuccess?.();
      onClose?.();
    } catch (err: any) {
      setError(err?.message || 'Error al iniciar sesión');
    } finally {
      setIsLoading(false);
    }
  };

  const handleOAuth = async (provider: 'google' | 'apple') => {
    setError(null);
    setIsLoading(true);
    try {
      await loginWithOAuth(provider);
      onToast?.(
        provider === 'google'
          ? 'Autenticado exitosamente con Google Workspace / Gmail'
          : 'Autenticado exitosamente con Apple ID'
      );
      onSuccess?.();
      onClose?.();
    } catch (err: any) {
      setError(err?.message || `Error con ${provider}`);
    } finally {
      setIsLoading(false);
    }
  };

  const handleGuest = () => {
    loginAsGuest();
    onToast?.('Has ingresado en Modo Invitado. Puedes estudiar la Biblia y ver los cultos.');
    onSuccess?.();
    onClose?.();
  };

  // Demo accounts for instant 1-click verification
  const demoAccounts: Array<{
    name: string;
    role: UserRole;
    email: string;
    badge: string;
    color: string;
  }> = [
    {
      name: 'Pastor David Ben-David',
      role: 'church_pastor_admin',
      email: 'pastor.admin@elshaddai.org',
      badge: 'Pastor Admin',
      color: 'border-[#D4AF37] bg-[#002147] text-white',
    },
    {
      name: 'Pastor Marcos Silva',
      role: 'sede_leader',
      email: 'pastor.norte@elshaddai.org',
      badge: 'Encargado Sede',
      color: 'border-slate-500 bg-slate-800 text-white',
    },
    {
      name: 'Hermana Raquel Soto',
      role: 'membership_manager',
      email: 'secretaria@elshaddai.org',
      badge: 'Membresías',
      color: 'border-emerald-500 bg-emerald-700 text-white',
    },
    {
      name: 'Hno. Daniel Peña',
      role: 'food_court_manager',
      email: 'kiosko@elshaddai.org',
      badge: 'Kiosko & Cafetería',
      color: 'border-[#FED65B] bg-[#F47B20] text-white',
    },
  ];

  const content = (
    <div className={`w-full max-w-xl mx-auto rounded-3xl overflow-hidden shadow-2xl border transition-all ${
      isDark
        ? 'bg-[#121318] border-white/10 text-[#F1F3F9]'
        : isSepia
        ? 'bg-[#FAF6EF] border-[#705335]/20 text-[#2D2319]'
        : 'bg-white border-[#002147]/15 text-[#1B1C19]'
    }`}>
      {/* Header Banner with Digital Sanctuary Identity */}
      <div className="relative bg-gradient-to-r from-[#002147] via-[#0B2B68] to-[#1E3A8A] text-white p-6 sm:p-8 text-center overflow-hidden">
        {isModal && onClose && (
          <button
            onClick={onClose}
            className="absolute top-4 right-4 p-2 rounded-full bg-white/10 hover:bg-white/20 text-white transition-colors cursor-pointer"
            aria-label="Cerrar modal de autenticación"
          >
            <X className="w-5 h-5" />
          </button>
        )}

        <div className="w-16 h-16 mx-auto rounded-2xl bg-white/10 p-2 border border-white/20 shadow-inner flex items-center justify-center mb-3">
          <ChurchLogo size="md" variant="symbol" showText={false} theme="dark" />
        </div>

        <span className="text-[#FED65B] text-xs font-bold uppercase tracking-widest flex items-center justify-center gap-1 mb-1">
          <Sparkles className="w-3.5 h-3.5" />
          Santuario Digital Eclesiástico
        </span>
        <h2 className="text-2xl font-bold font-serif">
          {mode === 'login' ? 'Iniciar Sesión' : 'Registro de Cuenta'}
        </h2>
        <p className="text-xs text-blue-100/80 max-w-md mx-auto mt-1">
          Acceso seguro para congregación, pastores, coordinadores ministeriales y líderes celulares.
        </p>

        {/* Tab Switcher */}
        <div className="flex bg-black/25 p-1 rounded-xl max-w-xs mx-auto mt-5 border border-white/10">
          <button
            type="button"
            onClick={() => {
              setMode('login');
              setError(null);
            }}
            className={`flex-1 py-1.5 text-xs font-bold rounded-lg transition-all cursor-pointer ${
              mode === 'login'
                ? 'bg-[#F47B20] text-white shadow-md'
                : 'text-white/70 hover:text-white'
            }`}
          >
            Ingresar
          </button>
          <button
            type="button"
            onClick={() => {
              setMode('register');
              setError(null);
            }}
            className={`flex-1 py-1.5 text-xs font-bold rounded-lg transition-all cursor-pointer ${
              mode === 'register'
                ? 'bg-[#F47B20] text-white shadow-md'
                : 'text-white/70 hover:text-white'
            }`}
          >
            Registrarme
          </button>
        </div>
      </div>

      <div className="p-6 sm:p-8 space-y-6">
        {error && (
          <div className="p-3.5 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/50 flex items-start gap-2.5 text-xs text-rose-700 dark:text-rose-300">
            <AlertCircle className="w-4 h-4 flex-shrink-0 mt-0.5 text-rose-600 dark:text-rose-400" />
            <span>{error}</span>
          </div>
        )}

        {/* OAuth Buttons (Google & Apple) */}
        <div className="space-y-2.5">
          <button
            type="button"
            onClick={() => handleOAuth('google')}
            disabled={isLoading}
            className={`w-full flex items-center justify-center gap-3 py-2.5 px-4 rounded-xl border text-xs font-bold transition-all cursor-pointer shadow-xs ${
              isDark
                ? 'bg-[#1C202E] border-white/15 hover:bg-[#252B3E] text-white'
                : 'bg-white border-slate-300 hover:bg-slate-50 text-slate-700'
            }`}
          >
            {/* Google G Logo SVG */}
            <svg className="w-4 h-4" viewBox="0 0 24 24">
              <path
                fill="#4285F4"
                d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"
              />
              <path
                fill="#34A853"
                d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"
              />
              <path
                fill="#FBBC05"
                d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z"
              />
              <path
                fill="#EA4335"
                d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z"
              />
            </svg>
            <span>Continuar con Google Workspace</span>
          </button>

          <button
            type="button"
            onClick={() => handleOAuth('apple')}
            disabled={isLoading}
            className={`w-full flex items-center justify-center gap-3 py-2.5 px-4 rounded-xl border text-xs font-bold transition-all cursor-pointer shadow-xs ${
              isDark
                ? 'bg-black border-white/20 hover:bg-neutral-900 text-white'
                : 'bg-black border-black hover:bg-neutral-800 text-white'
            }`}
          >
            {/* Apple Logo SVG */}
            <svg className="w-4 h-4 fill-current" viewBox="0 0 170 170">
              <path d="M150.37 130.25c-2.45 5.66-5.35 10.87-8.71 15.66-4.58 6.53-8.33 11.05-11.22 13.56-4.48 4.12-9.28 6.23-14.42 6.35-3.69 0-8.14-1.05-13.32-3.18-5.19-2.12-9.97-3.17-14.34-3.17-4.58 0-9.49 1.05-14.75 3.17-5.26 2.13-9.5 3.24-12.74 3.35-4.35.13-9.16-1.9-14.42-6.08-3.7-3.08-7.71-7.96-12.04-14.64-6.42-9.99-11.58-21.2-15.48-33.63-3.9-12.43-5.85-24.23-5.85-35.4 0-14.43 3.65-26.47 10.96-36.14 7.31-9.67 16.48-14.64 27.52-14.92 5.12 0 10.59 1.34 16.4 4.02 5.81 2.68 9.77 4.07 11.88 4.19 1.74 0 5.86-1.51 12.38-4.53 6.52-3.02 12.27-4.32 17.26-3.91 13.29.65 23.63 5.48 31.02 14.51-11.75 7.18-17.51 16.92-17.29 29.23.22 9.9 4.08 18.23 11.58 24.99 7.5 6.75 16.36 10.63 26.58 11.64-2.18 6.53-4.8 12.9-7.85 19.12zM119.22 33.64c0-7.39 2.67-14.28 8.01-20.67 5.34-6.39 11.96-10.37 19.86-11.97.22 1.3.33 2.61.33 3.92 0 7.28-2.73 14.33-8.19 21.15-5.46 6.82-12.18 10.63-20.16 11.44-.22-1.3-.33-2.61-.33-3.87z" />
            </svg>
            <span>Continuar con Apple ID</span>
          </button>
        </div>

        {/* Divider */}
        <div className="relative flex py-1 items-center">
          <div className="flex-grow border-t border-slate-200 dark:border-white/10"></div>
          <span className="flex-shrink mx-4 text-[11px] font-semibold uppercase tracking-wider text-slate-400">
            o con correo electrónico
          </span>
          <div className="flex-grow border-t border-slate-200 dark:border-white/10"></div>
        </div>

        {/* Email & Password Form */}
        <form onSubmit={handleEmailSubmit} className="space-y-4">
          {mode === 'register' && (
            <div>
              <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                Nombre Completo
              </label>
              <div className="relative">
                <User className="w-4 h-4 absolute left-3 top-3 text-slate-400" />
                <input
                  type="text"
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  placeholder="ej. Mateo Ben-David"
                  className="w-full pl-9 pr-4 py-2.5 rounded-xl border text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden bg-slate-50 dark:bg-[#1C202E] border-slate-200 dark:border-white/10"
                />
              </div>
            </div>
          )}

          <div>
            <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
              Correo Electrónico
            </label>
            <div className="relative">
              <Mail className="w-4 h-4 absolute left-3 top-3 text-slate-400" />
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="pastor@elshaddai.org"
                required
                className="w-full pl-9 pr-4 py-2.5 rounded-xl border text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden bg-slate-50 dark:bg-[#1C202E] border-slate-200 dark:border-white/10"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
              Contraseña Eclesiástica
            </label>
            <div className="relative">
              <Lock className="w-4 h-4 absolute left-3 top-3 text-slate-400" />
              <input
                type={showPassword ? 'text' : 'password'}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••••••"
                className="w-full pl-9 pr-10 py-2.5 rounded-xl border text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden bg-slate-50 dark:bg-[#1C202E] border-slate-200 dark:border-white/10"
              />
              <button
                type="button"
                onClick={() => setShowPassword(!showPassword)}
                className="absolute right-3 top-3 text-slate-400 hover:text-slate-600 dark:hover:text-white"
              >
                {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
              </button>
            </div>
          </div>

          {/* Church Selector on Register */}
          {mode === 'register' && (
            <div>
              <label className="block text-xs font-semibold mb-1 text-slate-700 dark:text-slate-300">
                Iglesia / Congregación Asignada
              </label>
              <div className="relative">
                <Building className="w-4 h-4 absolute left-3 top-3 text-slate-400" />
                <select
                  value={selectedChurchId}
                  onChange={(e) => setSelectedChurchId(e.target.value)}
                  className="w-full pl-9 pr-4 py-2.5 rounded-xl border text-xs bg-slate-50 dark:bg-[#1C202E] border-slate-200 dark:border-white/10 focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden"
                >
                  {availableChurches.map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.name} ({c.city})
                    </option>
                  ))}
                </select>
              </div>
            </div>
          )}

          {/* Submit Button */}
          <button
            type="submit"
            disabled={isLoading}
            className="w-full py-3 px-4 rounded-xl bg-gradient-to-r from-[#F47B20] to-[#E65100] hover:from-[#FA8930] hover:to-[#EF6C00] text-white text-xs font-bold shadow-lg shadow-[#F47B20]/20 flex items-center justify-center gap-2 cursor-pointer transition-all disabled:opacity-50"
          >
            {isLoading ? (
              <>
                <Loader2 className="w-4 h-4 animate-spin" />
                <span>Verificando credenciales...</span>
              </>
            ) : (
              <>
                <span>{mode === 'login' ? 'Iniciar Sesión' : 'Crear Cuenta Eclesiástica'}</span>
                <ArrowRight className="w-4 h-4" />
              </>
            )}
          </button>
        </form>

        {/* 1-Click Demo Accounts Selector */}
        <div className="p-4 rounded-2xl bg-slate-50 dark:bg-[#161822] border border-slate-200 dark:border-white/5 space-y-2.5">
          <div className="flex items-center justify-between">
            <span className="text-[11px] font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400 flex items-center gap-1.5">
              <ShieldCheck className="w-3.5 h-3.5 text-[#D4AF37]" />
              Acceso Rápido / Cuentas de Demostración
            </span>
            <span className="text-[10px] text-slate-400">1-clic</span>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
            {demoAccounts.map((acc) => (
              <button
                key={acc.email}
                type="button"
                onClick={() => {
                  setEmail(acc.email);
                  setSelectedRole(acc.role);
                  login(acc.email, acc.role).then(() => {
                    onToast?.(`Sesión iniciada como ${acc.name} (${acc.badge})`);
                    onSuccess?.();
                    onClose?.();
                  });
                }}
                className={`p-2.5 rounded-xl border text-left flex items-center justify-between cursor-pointer transition-all hover:scale-[1.02] shadow-2xs ${acc.color}`}
              >
                <div className="min-w-0 pr-2">
                  <p className="text-xs font-bold truncate">{acc.name}</p>
                  <p className="text-[10px] opacity-80 truncate">{acc.email}</p>
                </div>
                <span className="text-[10px] font-bold px-1.5 py-0.5 rounded-md bg-white/20 flex-shrink-0">
                  {acc.badge}
                </span>
              </button>
            ))}
          </div>
        </div>

        {/* Guest Mode Button */}
        <div className="text-center pt-1 border-t border-slate-100 dark:border-white/5">
          <button
            type="button"
            onClick={handleGuest}
            className="text-xs text-slate-500 dark:text-slate-400 hover:text-[#F47B20] dark:hover:text-[#FED65B] font-semibold inline-flex items-center gap-1 transition-colors cursor-pointer"
          >
            <span>Continuar como Invitado (Modo Lectura Bíblica)</span>
            <ArrowRight className="w-3.5 h-3.5" />
          </button>
        </div>
      </div>
    </div>
  );

  if (isModal) {
    return (
      <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs overflow-y-auto">
        {content}
      </div>
    );
  }

  return content;
};
