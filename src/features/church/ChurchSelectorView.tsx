import React, { useState, useEffect } from 'react';
import {
  Building2,
  MapPin,
  Users,
  CheckCircle2,
  ChevronRight,
  Search,
  Layers,
  ArrowRight,
  Sparkles,
  Shield,
  X,
  Plus,
  RefreshCw,
} from 'lucide-react';
import { useAuth } from '../auth/context/AuthContext';
import { TenantChurch, churchService } from '../../services/church.service';
import { ChurchAnexo } from '../../types';

interface ChurchSelectorViewProps {
  isOpen?: boolean;
  onClose?: () => void;
  onSelect?: (churchId: string, annexId?: string) => void;
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
  isModal?: boolean;
}

export const ChurchSelectorView: React.FC<ChurchSelectorViewProps> = ({
  isOpen = true,
  onClose,
  onSelect,
  onToast,
  currentTheme = 'light',
  isModal = true,
}) => {
  const {
    activeChurchId,
    activeAnnexId,
    switchChurch,
    availableChurches,
    user,
  } = useAuth();

  const [searchQuery, setSearchQuery] = useState('');
  const [selectedChurchId, setSelectedChurchId] = useState<string>(activeChurchId);
  const [selectedAnnexId, setSelectedAnnexId] = useState<string | undefined>(activeAnnexId || undefined);
  const [annexes, setAnnexes] = useState<ChurchAnexo[]>([]);
  const [loadingAnnexes, setLoadingAnnexes] = useState(false);

  // Fetch annexes when church is picked
  useEffect(() => {
    let isMounted = true;
    setLoadingAnnexes(true);
    churchService
      .getAnnexes(selectedChurchId)
      .then((data) => {
        if (isMounted) {
          setAnnexes(data);
          if (data.length > 0 && !selectedAnnexId) {
            setSelectedAnnexId(data[0].id);
          }
        }
      })
      .catch((err) => console.warn('Could not load annexes', err))
      .finally(() => {
        if (isMounted) setLoadingAnnexes(false);
      });
    return () => {
      isMounted = false;
    };
  }, [selectedChurchId]);

  if (isModal && !isOpen) return null;

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  const filteredChurches = availableChurches.filter(
    (c) =>
      c.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
      c.city.toLowerCase().includes(searchQuery.toLowerCase()) ||
      c.denomination.toLowerCase().includes(searchQuery.toLowerCase())
  );

  const handleConfirmSwitch = () => {
    const targetChurch = availableChurches.find((c) => c.id === selectedChurchId);
    const targetAnnex = annexes.find((a) => a.id === selectedAnnexId);

    switchChurch(
      selectedChurchId,
      selectedAnnexId,
      targetChurch?.name,
      targetAnnex?.name
    );

    onToast?.(
      `Tenant activo cambiado a: ${targetChurch?.name || selectedChurchId}${
        targetAnnex ? ` (${targetAnnex.name})` : ''
      }`
    );

    onSelect?.(selectedChurchId, selectedAnnexId);
    onClose?.();
  };

  const modalContainerClass = isModal
    ? 'fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/65 backdrop-blur-xs overflow-y-auto'
    : 'w-full max-w-4xl mx-auto my-6';

  const cardBg = isDark
    ? 'bg-[#121318] border-white/10 text-white'
    : isSepia
    ? 'bg-[#FAF6EF] border-[#705335]/20 text-[#2D2319]'
    : 'bg-white border-[#002147]/15 text-[#1B1C19]';

  return (
    <div className={modalContainerClass}>
      <div
        className={`w-full max-w-3xl rounded-3xl overflow-hidden shadow-2xl border transition-all ${cardBg}`}
      >
        {/* Header with Digital Sanctuary Design */}
        <div className="relative bg-gradient-to-r from-[#002147] via-[#0B2B68] to-[#1E3A8A] text-white p-6 sm:p-7">
          {isModal && onClose && (
            <button
              onClick={onClose}
              className="absolute top-5 right-5 p-2 rounded-full bg-white/10 hover:bg-white/20 text-white transition-colors cursor-pointer"
              aria-label="Cerrar selector"
            >
              <X className="w-5 h-5" />
            </button>
          )}

          <div className="flex items-center gap-2 text-[#FED65B] text-xs font-bold uppercase tracking-wider mb-1">
            <Building2 className="w-4 h-4" />
            <span>Multi-Tenant Church Architecture (MVP 2)</span>
          </div>

          <h2 className="text-2xl font-bold font-serif">
            Seleccionar Congregación & Filial Activa
          </h2>
          <p className="text-xs text-blue-100/80 mt-1 max-w-xl">
            Cambia entre las iglesias y anexos que administras. Las peticiones a la API inyectarán automáticamente el encabezado <code className="bg-white/10 px-1.5 py-0.5 rounded text-white font-mono">X-Church-Id</code>.
          </p>

          {/* Search bar */}
          <div className="relative mt-4">
            <Search className="w-4 h-4 absolute left-3.5 top-3 text-slate-300" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Buscar por nombre, denominación o ciudad..."
              className="w-full pl-10 pr-4 py-2 rounded-xl bg-white/10 border border-white/20 text-white placeholder-slate-300 text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden"
            />
          </div>
        </div>

        {/* Body Content */}
        <div className="p-6 sm:p-7 space-y-6">
          {/* Church List */}
          <div>
            <div className="flex items-center justify-between mb-3">
              <label className="text-xs font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400">
                1. Selecciona la Iglesia / Red Eclesiástica
              </label>
              <span className="text-[11px] text-slate-400">
                {filteredChurches.length} congregaciones disponibles
              </span>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
              {filteredChurches.map((church) => {
                const isSelected = selectedChurchId === church.id;
                const isCurrentActive = activeChurchId === church.id;

                return (
                  <button
                    key={church.id}
                    type="button"
                    onClick={() => {
                      setSelectedChurchId(church.id);
                      setSelectedAnnexId(undefined);
                    }}
                    className={`p-4 rounded-2xl border text-left transition-all cursor-pointer flex flex-col justify-between relative ${
                      isSelected
                        ? 'border-[#F47B20] bg-[#F47B20]/5 ring-2 ring-[#F47B20]/30 shadow-md'
                        : isDark
                        ? 'bg-[#1A1C24] border-white/10 hover:border-white/20'
                        : 'bg-slate-50 border-slate-200 hover:border-slate-300'
                    }`}
                  >
                    {church.isHeadquarters && (
                      <span className="absolute top-3 right-3 px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#002147] text-white border border-[#D4AF37]/50 shadow-xs">
                        Sede Matriz
                      </span>
                    )}

                    <div className="space-y-2">
                      <div className="w-10 h-10 rounded-xl overflow-hidden bg-slate-200 dark:bg-slate-800 border border-slate-300 dark:border-slate-700 flex items-center justify-center">
                        {church.logoUrl ? (
                          <img
                            src={church.logoUrl}
                            alt={church.name}
                            className="w-full h-full object-cover"
                          />
                        ) : (
                          <Building2 className="w-5 h-5 text-slate-400" />
                        )}
                      </div>

                      <div>
                        <h3 className="text-xs font-bold leading-snug line-clamp-2">
                          {church.name}
                        </h3>
                        <p className="text-[11px] text-slate-500 dark:text-slate-400 mt-0.5">
                          {church.denomination}
                        </p>
                      </div>

                      <div className="flex items-center gap-1.5 text-[11px] text-slate-500 dark:text-slate-400">
                        <MapPin className="w-3.5 h-3.5 text-[#F47B20] flex-shrink-0" />
                        <span className="truncate">{church.city}, {church.country}</span>
                      </div>
                    </div>

                    <div className="mt-4 pt-3 border-t border-slate-200/60 dark:border-white/5 flex items-center justify-between text-[11px]">
                      <span className="text-slate-500 dark:text-slate-400 flex items-center gap-1">
                        <Users className="w-3 h-3" />
                        {church.memberCount} miembros
                      </span>

                      {isCurrentActive && (
                        <span className="text-emerald-600 dark:text-emerald-400 font-bold flex items-center gap-0.5 text-[10px]">
                          <CheckCircle2 className="w-3 h-3" />
                          Activa
                        </span>
                      )}
                    </div>
                  </button>
                );
              })}
            </div>
          </div>

          {/* Annex / Branch Selector */}
          <div>
            <div className="flex items-center justify-between mb-3">
              <label className="text-xs font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400 flex items-center gap-1.5">
                <Layers className="w-3.5 h-3.5 text-[#00A3E0]" />
                2. Selecciona Sede o Anexo Específico
              </label>
              {loadingAnnexes && (
                <span className="text-[11px] text-slate-400 flex items-center gap-1">
                  <RefreshCw className="w-3 h-3 animate-spin" />
                  Cargando anexos...
                </span>
              )}
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-2.5">
              {/* Option for General Church / Headquarters */}
              <button
                type="button"
                onClick={() => setSelectedAnnexId('annex_central')}
                className={`p-3 rounded-xl border text-left cursor-pointer transition-all flex items-center justify-between ${
                  selectedAnnexId === 'annex_central' || !selectedAnnexId
                    ? 'border-[#00A3E0] bg-[#00A3E0]/10 ring-1 ring-[#00A3E0]'
                    : isDark
                    ? 'bg-[#181A22] border-white/10 hover:border-white/20'
                    : 'bg-white border-slate-200 hover:border-slate-300'
                }`}
              >
                <div className="min-w-0 pr-2">
                  <p className="text-xs font-bold truncate">Templo Principal / Matriz</p>
                  <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                    Sede General & Santuario
                  </p>
                </div>
                {(selectedAnnexId === 'annex_central' || !selectedAnnexId) && (
                  <CheckCircle2 className="w-4 h-4 text-[#00A3E0] flex-shrink-0" />
                )}
              </button>

              {annexes.map((annex) => {
                const isSelected = selectedAnnexId === annex.id;
                return (
                  <button
                    key={annex.id}
                    type="button"
                    onClick={() => setSelectedAnnexId(annex.id)}
                    className={`p-3 rounded-xl border text-left cursor-pointer transition-all flex items-center justify-between ${
                      isSelected
                        ? 'border-[#00A3E0] bg-[#00A3E0]/10 ring-1 ring-[#00A3E0]'
                        : isDark
                        ? 'bg-[#181A22] border-white/10 hover:border-white/20'
                        : 'bg-white border-slate-200 hover:border-slate-300'
                    }`}
                  >
                    <div className="min-w-0 pr-2">
                      <p className="text-xs font-bold truncate">{annex.name}</p>
                      <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                        {annex.address}
                      </p>
                    </div>
                    {isSelected && (
                      <CheckCircle2 className="w-4 h-4 text-[#00A3E0] flex-shrink-0" />
                    )}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Active Tenant Summary & Confirm */}
          <div className="pt-4 border-t border-slate-200 dark:border-white/10 flex flex-col sm:flex-row items-center justify-between gap-4">
            <div className="text-xs text-slate-500 dark:text-slate-400 w-full sm:w-auto">
              <span className="font-semibold text-slate-700 dark:text-slate-200">
                Tenant Seleccionado:
              </span>{' '}
              <span className="text-[#F47B20] font-bold">
                {availableChurches.find((c) => c.id === selectedChurchId)?.name}
              </span>
              {selectedAnnexId && (
                <span className="ml-1 text-[#00A3E0] font-medium">
                  •{' '}
                  {annexes.find((a) => a.id === selectedAnnexId)?.name || 'Templo Principal'}
                </span>
              )}
            </div>

            <div className="flex items-center gap-2 w-full sm:w-auto justify-end">
              {isModal && onClose && (
                <button
                  type="button"
                  onClick={onClose}
                  className="px-4 py-2.5 rounded-xl border border-slate-300 dark:border-white/15 text-xs font-bold text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-white/5 transition-colors cursor-pointer"
                >
                  Cancelar
                </button>
              )}

              <button
                type="button"
                onClick={handleConfirmSwitch}
                className="px-6 py-2.5 rounded-xl bg-gradient-to-r from-[#F47B20] to-[#E65100] hover:from-[#FA8930] hover:to-[#EF6C00] text-white text-xs font-bold shadow-lg shadow-[#F47B20]/25 flex items-center justify-center gap-2 cursor-pointer transition-all"
              >
                <span>Confirmar y Conmutar Tenant</span>
                <ArrowRight className="w-4 h-4" />
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
