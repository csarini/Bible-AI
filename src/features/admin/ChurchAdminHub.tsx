import React, { useState, useEffect } from 'react';
import {
  Building2,
  Users,
  Utensils,
  Calendar,
  Bell,
  BookOpen,
  Shield,
  Layers,
  Flame,
  Tv,
  ArrowRight,
  Sparkles,
  MapPin,
  RefreshCw,
  SlidersHorizontal,
} from 'lucide-react';
import { RoleGuard } from '../auth/guards/RoleGuard';
import { useAuth } from '../auth/context/AuthContext';
import { AnnexManagerView } from './AnnexManagerView';
import { CellManagerView } from './CellManagerView';
import { RoleAssignmentView } from './RoleAssignmentView';
import { FoodCourtAdminView } from './FoodCourtAdminView';
import { MembershipManagerView } from './MembershipManagerView';
import { EventsAdminView } from './EventsAdminView';
import { AnnouncementsAdminView } from './AnnouncementsAdminView';
import { SermonsAdminView } from './SermonsAdminView';
import { PulpitModeView } from './PulpitModeView';
import { ChurchSelectorView } from '../church/ChurchSelectorView';
import { ROLE_METADATA } from '../auth/types';

export type ChurchAdminTab =
  | 'annexes'
  | 'cells'
  | 'roles'
  | 'food-court'
  | 'memberships'
  | 'events'
  | 'announcements'
  | 'sermons'
  | 'pulpit';

interface ChurchAdminHubProps {
  initialTab?: ChurchAdminTab;
  onNavigateTab?: (tab: ChurchAdminTab) => void;
  onNavigateToScripture?: (bookId: string, chapter: number, verse?: number) => void;
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
  onNavigateHome?: () => void;
}

export const ChurchAdminHub: React.FC<ChurchAdminHubProps> = ({
  initialTab = 'annexes',
  onNavigateTab,
  onNavigateToScripture,
  onToast,
  currentTheme = 'light',
  onNavigateHome,
}) => {
  const {
    user,
    currentRole,
    activeChurch,
    activeAnnexId,
    openChurchSelector,
    isChurchSelectorOpen,
    closeChurchSelector,
  } = useAuth();

  const [activeTab, setActiveTab] = useState<ChurchAdminTab>(initialTab);

  useEffect(() => {
    if (initialTab) {
      setActiveTab(initialTab);
    }
  }, [initialTab]);

  const handleSelectTab = (tab: ChurchAdminTab) => {
    setActiveTab(tab);
    onNavigateTab?.(tab);
  };

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  const roleMeta = ROLE_METADATA[currentRole];

  const adminTabsConfig: Array<{
    id: ChurchAdminTab;
    label: string;
    icon: any;
    allowedRoles?: Array<keyof typeof ROLE_METADATA>;
    badge?: string;
  }> = [
    {
      id: 'annexes',
      label: 'Sedes & Anexos',
      icon: Building2,
      badge: 'Filiales',
    },
    {
      id: 'cells',
      label: 'Células en Hogares',
      icon: Flame,
      badge: 'Red Celular',
    },
    {
      id: 'roles',
      label: 'Roles & Seguridad',
      icon: Shield,
      badge: 'RBAC',
    },
    {
      id: 'food-court',
      label: 'Kiosko & Cafetería',
      icon: Utensils,
      badge: 'Menú Día/Noche',
    },
    {
      id: 'memberships',
      label: 'Membresías Móviles',
      icon: Users,
      badge: 'Flutter',
    },
    {
      id: 'events',
      label: 'Eventos & Cultos',
      icon: Calendar,
      badge: 'Servicios',
    },
    {
      id: 'announcements',
      label: 'Avisos Push FCM',
      icon: Bell,
      badge: 'Difusión',
    },
    {
      id: 'sermons',
      label: 'Sermones & Bosquejos',
      icon: BookOpen,
      badge: 'Exégesis',
    },
    {
      id: 'pulpit',
      label: 'Púlpito en Vivo',
      icon: Tv,
      badge: 'Streaming',
    },
  ];

  return (
    <div className="w-full max-w-7xl mx-auto px-3 sm:px-6 py-4 space-y-6">
      {/* Top Sanctuary Tenant Bar */}
      <div className="rounded-3xl p-5 sm:p-6 bg-gradient-to-r from-[#002147] via-[#0B2B68] to-[#1E3A8A] text-white shadow-xl relative overflow-hidden">
        {/* Background decorative elements */}
        <div className="absolute -right-8 -bottom-8 w-56 h-56 rounded-full bg-white/5 pointer-events-none blur-xl" />
        <div className="absolute top-0 right-1/4 w-32 h-32 rounded-full bg-[#F47B20]/10 pointer-events-none blur-2xl" />

        <div className="relative flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
          <div className="space-y-1">
            <div className="flex flex-wrap items-center gap-2">
              <span className="px-2.5 py-0.5 rounded-full text-[11px] font-bold uppercase tracking-wider bg-[#F47B20] text-white shadow-xs flex items-center gap-1">
                <Building2 className="w-3.5 h-3.5" />
                Tenant Activo
              </span>

              <span className="px-2.5 py-0.5 rounded-full text-[11px] font-bold uppercase tracking-wider bg-white/10 text-[#FED65B] border border-white/15">
                {roleMeta?.shortLabel || currentRole}
              </span>
            </div>

            <h1 className="text-2xl sm:text-3xl font-bold font-serif tracking-tight mt-1">
              {activeChurch?.name || 'Iglesia El-Shaddai Central'}
            </h1>

            <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-blue-100/80 pt-1">
              <span className="flex items-center gap-1">
                <MapPin className="w-3.5 h-3.5 text-[#F47B20]" />
                {activeChurch?.city || 'Santiago Centro'}, {activeChurch?.country || 'Chile'}
              </span>
              <span>•</span>
              <span>
                <strong>Pastor Principal:</strong> {activeChurch?.mainPastor || 'David Ben-David'}
              </span>
              <span>•</span>
              <span className="text-[#FED65B] font-medium">
                {activeChurch?.denomination || 'Evangélica Pentecostal'}
              </span>
            </div>
          </div>

          {/* Action Switcher Button */}
          <div className="flex items-center gap-2 self-stretch sm:self-auto justify-end">
            <button
              type="button"
              onClick={openChurchSelector}
              className="px-4 py-2.5 rounded-2xl bg-white/10 hover:bg-white/20 text-white text-xs font-bold border border-white/20 shadow-md flex items-center gap-2 cursor-pointer transition-all hover:scale-105 active:scale-95"
            >
              <RefreshCw className="w-3.5 h-3.5 text-[#FED65B]" />
              <span>Conmutar Congregación</span>
            </button>
          </div>
        </div>
      </div>

      {/* Tabs Navigation Bar (Scrollable on mobile) */}
      <div className="flex items-center gap-1.5 overflow-x-auto pb-2 scrollbar-none border-b border-slate-200 dark:border-white/10">
        {adminTabsConfig.map((tab) => {
          const Icon = tab.icon;
          const isActive = activeTab === tab.id;

          return (
            <button
              key={tab.id}
              type="button"
              onClick={() => handleSelectTab(tab.id)}
              className={`flex items-center gap-2 px-4 py-2.5 rounded-2xl text-xs font-bold transition-all cursor-pointer whitespace-nowrap flex-shrink-0 ${
                isActive
                  ? 'bg-[#002147] text-white shadow-md shadow-[#002147]/20 dark:bg-[#F47B20]'
                  : isDark
                  ? 'bg-[#181B26] text-slate-300 hover:bg-[#202534] border border-white/5'
                  : isSepia
                  ? 'bg-[#EFE6D8] text-[#3D2D1D] hover:bg-[#E5DAC8]'
                  : 'bg-slate-100 text-slate-700 hover:bg-slate-200'
              }`}
            >
              <Icon className={`w-4 h-4 ${isActive ? 'text-[#FED65B]' : 'text-slate-400'}`} />
              <span>{tab.label}</span>
              {tab.badge && (
                <span
                  className={`text-[9px] px-1.5 py-0.2 rounded-md ${
                    isActive
                      ? 'bg-white/20 text-white'
                      : 'bg-black/5 dark:bg-white/10 text-slate-500 dark:text-slate-400'
                  }`}
                >
                  {tab.badge}
                </span>
              )}
            </button>
          );
        })}
      </div>

      {/* Active Sub-View Canvas with RBAC Protection */}
      <div className="w-full">
        {activeTab === 'annexes' && (
          <RoleGuard
            allowedRoles={['church_pastor_admin', 'sede_leader', 'annex_pastor_leader']}
          >
            <AnnexManagerView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'cells' && (
          <RoleGuard
            allowedRoles={[
              'church_pastor_admin',
              'sede_leader',
              'annex_pastor_leader',
              'celula_leader',
            ]}
          >
            <CellManagerView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'roles' && (
          <RoleGuard allowedRoles={['church_pastor_admin', 'sede_leader']}>
            <RoleAssignmentView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'food-court' && (
          <RoleGuard module="food_court">
            <FoodCourtAdminView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'memberships' && (
          <RoleGuard module="memberships">
            <MembershipManagerView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'events' && (
          <RoleGuard module="events">
            <EventsAdminView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'announcements' && (
          <RoleGuard module="announcements">
            <AnnouncementsAdminView onToast={onToast} currentTheme={currentTheme} />
          </RoleGuard>
        )}

        {activeTab === 'sermons' && (
          <RoleGuard module="sermons">
            <SermonsAdminView
              onNavigateToScripture={onNavigateToScripture}
              onToast={onToast}
              currentTheme={currentTheme}
            />
          </RoleGuard>
        )}

        {activeTab === 'pulpit' && (
          <RoleGuard module="pulpit_mode">
            <PulpitModeView
              onToast={onToast}
              onExitPulpit={() => handleSelectTab('sermons')}
            />
          </RoleGuard>
        )}
      </div>

      {/* Multi-Tenant Church Selector Modal */}
      <ChurchSelectorView
        isOpen={isChurchSelectorOpen}
        onClose={closeChurchSelector}
        onToast={onToast}
        currentTheme={currentTheme}
        isModal={true}
      />
    </div>
  );
};
