import React, { useState, useEffect } from 'react';
import {
  Shield,
  UserCheck,
  Search,
  Plus,
  Edit2,
  Trash2,
  Utensils,
  Bell,
  Calendar,
  Users,
  CheckCircle2,
  KeyRound,
  X,
  Save,
  Lock,
  Layers,
  Sparkles,
} from 'lucide-react';
import { UserRole, ROLE_METADATA } from '../auth/types';
import { useAuth } from '../auth/context/AuthContext';
import {
  MemberRoleAssignment,
  securityRolesService,
} from '../../services/security_roles.service';

interface RoleAssignmentViewProps {
  onToast?: (msg: string) => void;
  currentTheme?: 'light' | 'sepia' | 'dark';
}

export const RoleAssignmentView: React.FC<RoleAssignmentViewProps> = ({
  onToast,
  currentTheme = 'light',
}) => {
  const { currentRole, switchRole, activeChurch } = useAuth();
  const [assignments, setAssignments] = useState<MemberRoleAssignment[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedRoleFilter, setSelectedRoleFilter] = useState<string>('all');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingAssignment, setEditingAssignment] = useState<Partial<MemberRoleAssignment> | null>(null);

  const isDark = currentTheme === 'dark';
  const isSepia = currentTheme === 'sepia';

  useEffect(() => {
    setAssignments(securityRolesService.getAssignments());
    return securityRolesService.subscribe(() => {
      setAssignments(securityRolesService.getAssignments());
    });
  }, []);

  const handleOpenCreate = () => {
    setEditingAssignment({
      memberName: '',
      memberEmail: '',
      memberPhone: '+56 9 ',
      role: 'membership_manager',
      scope: 'general',
      scopeName: activeChurch?.name || 'Toda la Iglesia',
      status: 'active',
      notes: 'Asignación de rol funcional ministerial',
      permissions: {
        canApproveLocalMembers: true,
      },
    });
    setIsModalOpen(true);
  };

  const handleOpenEdit = (asgn: MemberRoleAssignment) => {
    setEditingAssignment({ ...asgn });
    setIsModalOpen(true);
  };

  const handleDelete = (id: string, name: string) => {
    if (!window.confirm(`¿Revocar asignación de rol para ${name}?`)) return;
    securityRolesService.deleteAssignment(id);
    setAssignments(securityRolesService.getAssignments());
    onToast?.(`Rol revocado para ${name}`);
  };

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingAssignment || !editingAssignment.memberName || !editingAssignment.memberEmail) {
      onToast?.('Por favor completa el nombre y correo del miembro.');
      return;
    }

    const assignmentToSave = {
      id: editingAssignment.id,
      memberId: editingAssignment.memberId || `mem_${Date.now()}`,
      memberName: editingAssignment.memberName,
      memberEmail: editingAssignment.memberEmail,
      memberPhone: editingAssignment.memberPhone,
      avatarUrl:
        editingAssignment.avatarUrl ||
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150&auto=format&fit=crop&q=80',
      role: editingAssignment.role || 'membership_manager',
      scope: editingAssignment.scope || 'general',
      scopeTargetId: editingAssignment.scopeTargetId,
      scopeName: editingAssignment.scopeName || activeChurch?.name || 'Congregación',
      status: editingAssignment.status || 'active',
      assignedBy: 'Pastor David Ben-David',
      notes: editingAssignment.notes || '',
      permissions: editingAssignment.permissions || {},
    };

    securityRolesService.assignRole(assignmentToSave);
    setAssignments(securityRolesService.getAssignments());
    setIsModalOpen(false);
    setEditingAssignment(null);
    onToast?.(`Rol asignado exitosamente a ${assignmentToSave.memberName}`);
  };

  const FUNCTIONAL_ROLES: Array<{
    id: UserRole;
    title: string;
    description: string;
    icon: any;
    color: string;
    badge: string;
  }> = [
    {
      id: 'membership_manager',
      title: 'Encargado de Membresías & Secretaría',
      description: 'Revisa y Aprueba/Rechaza solicitudes de ingreso enviadas desde la app móvil Flutter.',
      icon: Users,
      color: 'text-emerald-500 bg-emerald-500/10 border-emerald-500/30',
      badge: 'Membresías',
    },
    {
      id: 'food_court_manager',
      title: 'Encargado de Kiosko / Cafetería',
      description: 'Administra menús de turnos Día/Noche, precios de platos y disponibilidad en vivo.',
      icon: Utensils,
      color: 'text-[#F47B20] bg-[#F47B20]/10 border-[#F47B20]/30',
      badge: 'Cafetería & Kiosko',
    },
    {
      id: 'event_coordinator',
      title: 'Coordinador de Eventos & Logística',
      description: 'Crea eventos eclesiásticos con toggles de servicios (Comida 🍔, Niños 👶, Libros 📚).',
      icon: Calendar,
      color: 'text-purple-500 bg-purple-500/10 border-purple-500/30',
      badge: 'Eventos',
    },
    {
      id: 'media_announcer',
      title: 'Locutor / Medios & Notificaciones',
      description: 'Redacta boletines y dispara avisos push FCM segmentados por sede o anexo.',
      icon: Bell,
      color: 'text-sky-500 bg-sky-500/10 border-sky-500/30',
      badge: 'Avisos FCM',
    },
  ];

  const filteredAssignments = assignments.filter((a) => {
    const matchesSearch =
      a.memberName.toLowerCase().includes(searchQuery.toLowerCase()) ||
      a.memberEmail.toLowerCase().includes(searchQuery.toLowerCase()) ||
      a.scopeName.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesRole = selectedRoleFilter === 'all' || a.role === selectedRoleFilter;
    return matchesSearch && matchesRole;
  });

  const cardBg = isDark
    ? 'bg-[#161922] border-white/10 text-white'
    : isSepia
    ? 'bg-[#FAF6EF] border-[#705335]/20 text-[#2D2319]'
    : 'bg-white border-[#002147]/15 text-[#1B1C19]';

  return (
    <div className="space-y-6 w-full">
      {/* Top Banner */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-5 rounded-2xl bg-gradient-to-r from-[#1E293B] via-[#0F172A] to-[#002147] text-white shadow-md">
        <div>
          <span className="text-[11px] uppercase tracking-wider text-[#FED65B] font-bold flex items-center gap-1.5 mb-1">
            <Shield className="w-3.5 h-3.5" />
            Control de Seguridad & RBAC • {activeChurch?.name}
          </span>
          <h2 className="text-xl font-bold font-serif">
            Asignación de Roles Eclesiásticos y Funcionales
          </h2>
          <p className="text-xs text-slate-300 mt-0.5">
            Otorga permisos delegados a miembros aprobados para gestionar áreas clave sin requerir privilegios pastorales totales.
          </p>
        </div>

        <button
          type="button"
          onClick={handleOpenCreate}
          className="px-4 py-2.5 rounded-xl bg-[#F47B20] hover:bg-[#FF882E] text-white text-xs font-bold shadow-md flex items-center gap-2 cursor-pointer transition-all flex-shrink-0"
        >
          <Plus className="w-4 h-4" />
          <span>Nueva Asignación de Rol</span>
        </button>
      </div>

      {/* 4 Functional Areas Overview Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3">
        {FUNCTIONAL_ROLES.map((fr) => {
          const Icon = fr.icon;
          const count = assignments.filter((a) => a.role === fr.id).length;
          const isSimulating = currentRole === fr.id;

          return (
            <div
              key={fr.id}
              className={`p-4 rounded-2xl border flex flex-col justify-between transition-all ${cardBg}`}
            >
              <div className="space-y-2">
                <div className="flex items-center justify-between">
                  <div
                    className={`w-9 h-9 rounded-xl flex items-center justify-center border ${fr.color}`}
                  >
                    <Icon className="w-5 h-5" />
                  </div>
                  <span className="text-xs font-bold px-2 py-0.5 rounded-full bg-slate-100 dark:bg-white/10 text-slate-700 dark:text-slate-300">
                    {count} asignado{count !== 1 ? 's' : ''}
                  </span>
                </div>

                <h3 className="text-xs font-bold line-clamp-1">{fr.title}</h3>
                <p className="text-[11px] text-slate-500 dark:text-slate-400 line-clamp-2">
                  {fr.description}
                </p>
              </div>

              <div className="mt-4 pt-3 border-t border-slate-200/60 dark:border-white/5 flex items-center justify-between">
                <button
                  type="button"
                  onClick={() => setSelectedRoleFilter(fr.id)}
                  className="text-[11px] font-semibold text-[#00A3E0] hover:underline cursor-pointer"
                >
                  Filtrar lista
                </button>

                <button
                  type="button"
                  onClick={() => {
                    switchRole(fr.id);
                    onToast?.(`Rol conmutado a: ${ROLE_METADATA[fr.id]?.label}`);
                  }}
                  className={`px-2 py-1 rounded-lg text-[10px] font-bold border cursor-pointer transition-all ${
                    isSimulating
                      ? 'bg-[#F47B20] text-white border-[#F47B20]'
                      : 'bg-slate-50 dark:bg-white/5 text-slate-600 dark:text-slate-300 hover:bg-slate-100 border-slate-200 dark:border-white/10'
                  }`}
                  title="Simular vista con este rol"
                >
                  {isSimulating ? 'Activo en Sesión' : 'Probar Rol'}
                </button>
              </div>
            </div>
          );
        })}
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 absolute left-3.5 top-3 text-slate-400" />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Buscar por nombre, correo o sede..."
            className="w-full pl-9 pr-4 py-2 rounded-xl border text-xs focus:ring-2 focus:ring-[#F47B20] focus:outline-hidden bg-white dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
          />
        </div>

        <div className="flex flex-wrap gap-1.5 self-start sm:self-center">
          <button
            type="button"
            onClick={() => setSelectedRoleFilter('all')}
            className={`px-3 py-1 rounded-lg text-xs font-semibold cursor-pointer transition-all ${
              selectedRoleFilter === 'all'
                ? 'bg-[#002147] text-white shadow-xs'
                : 'bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-slate-300 hover:bg-slate-200'
            }`}
          >
            Todos
          </button>
          {FUNCTIONAL_ROLES.map((fr) => (
            <button
              key={fr.id}
              type="button"
              onClick={() => setSelectedRoleFilter(fr.id)}
              className={`px-3 py-1 rounded-lg text-xs font-semibold cursor-pointer transition-all ${
                selectedRoleFilter === fr.id
                  ? 'bg-[#002147] text-white shadow-xs'
                  : 'bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-slate-300 hover:bg-slate-200'
              }`}
            >
              {fr.badge}
            </button>
          ))}
        </div>
      </div>

      {/* Table / Cards of Current Role Assignments */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
        {filteredAssignments.map((asgn) => {
          const roleMeta = ROLE_METADATA[asgn.role];
          return (
            <div
              key={asgn.id}
              className={`p-5 rounded-2xl border shadow-sm flex flex-col justify-between transition-all hover:shadow-md ${cardBg}`}
            >
              <div className="space-y-3">
                <div className="flex items-start justify-between gap-2">
                  <div className="flex items-center gap-2.5">
                    <img
                      src={asgn.avatarUrl}
                      alt={asgn.memberName}
                      className="w-10 h-10 rounded-xl object-cover border border-slate-200 dark:border-slate-700"
                    />
                    <div>
                      <h3 className="text-xs font-bold leading-tight">{asgn.memberName}</h3>
                      <p className="text-[11px] text-slate-500 dark:text-slate-400">
                        {asgn.memberEmail}
                      </p>
                    </div>
                  </div>

                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => handleOpenEdit(asgn)}
                      className="p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-white/10 text-slate-400 hover:text-[#F47B20] transition-colors cursor-pointer"
                    >
                      <Edit2 className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => handleDelete(asgn.id, asgn.memberName)}
                      className="p-1.5 rounded-lg hover:bg-rose-50 dark:hover:bg-rose-950/40 text-slate-400 hover:text-rose-500 transition-colors cursor-pointer"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>

                <div className="space-y-1.5 text-xs text-slate-600 dark:text-slate-300 pt-1">
                  <div>
                    <span className="text-[10px] uppercase font-bold text-slate-400 block">
                      Rol Asignado
                    </span>
                    <span
                      className={`inline-block mt-0.5 px-2.5 py-0.5 rounded-md text-[11px] font-bold border ${
                        roleMeta?.badgeColor || 'bg-slate-800 text-white'
                      }`}
                    >
                      {roleMeta?.shortLabel || asgn.role}
                    </span>
                  </div>

                  <div className="pt-1">
                    <span className="text-[10px] uppercase font-bold text-slate-400 block">
                      Ámbito Territorial
                    </span>
                    <span className="font-semibold text-slate-700 dark:text-slate-200">
                      {asgn.scopeName}
                    </span>
                  </div>

                  {asgn.notes && (
                    <p className="text-[11px] text-slate-500 dark:text-slate-400 italic pt-1 line-clamp-2">
                      "{asgn.notes}"
                    </p>
                  )}
                </div>
              </div>

              <div className="mt-4 pt-3 border-t border-slate-200/60 dark:border-white/5 flex items-center justify-between text-[11px]">
                <span className="text-slate-400">Desde: {asgn.assignedDate}</span>
                <button
                  type="button"
                  onClick={() => {
                    switchRole(asgn.role);
                    onToast?.(`Sesión simulada como ${asgn.memberName} (${roleMeta?.shortLabel})`);
                  }}
                  className="text-xs font-bold text-[#F47B20] hover:underline cursor-pointer"
                >
                  Conmutar Rol
                </button>
              </div>
            </div>
          );
        })}
      </div>

      {/* Modal: Create/Edit Role Assignment */}
      {isModalOpen && editingAssignment && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs">
          <div
            className={`w-full max-w-lg rounded-2xl overflow-hidden shadow-2xl border ${cardBg}`}
          >
            <div className="flex items-center justify-between p-5 bg-[#1E293B] text-white">
              <div className="flex items-center gap-2">
                <Shield className="w-5 h-5 text-[#FED65B]" />
                <h3 className="text-base font-bold font-serif">
                  {editingAssignment.id ? 'Modificar Rol Ministerial' : 'Asignar Rol Funcional'}
                </h3>
              </div>
              <button
                onClick={() => setIsModalOpen(false)}
                className="p-1.5 rounded-full hover:bg-white/10 text-white"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleSave} className="p-5 space-y-4 text-xs">
              <div>
                <label className="block font-semibold mb-1">Nombre Completo del Miembro *</label>
                <input
                  type="text"
                  required
                  value={editingAssignment.memberName || ''}
                  onChange={(e) =>
                    setEditingAssignment({ ...editingAssignment, memberName: e.target.value })
                  }
                  placeholder="ej. Daniel Peña Morales"
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div>
                <label className="block font-semibold mb-1">Correo Electrónico *</label>
                <input
                  type="email"
                  required
                  value={editingAssignment.memberEmail || ''}
                  onChange={(e) =>
                    setEditingAssignment({ ...editingAssignment, memberEmail: e.target.value })
                  }
                  placeholder="daniel.pena@elshaddai.org"
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-semibold mb-1">Rol a Asignar *</label>
                  <select
                    value={editingAssignment.role || 'membership_manager'}
                    onChange={(e: any) =>
                      setEditingAssignment({ ...editingAssignment, role: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  >
                    {FUNCTIONAL_ROLES.map((r) => (
                      <option key={r.id} value={r.id}>
                        {r.title}
                      </option>
                    ))}
                    <option value="annex_pastor_leader">Pastor / Encargado de Anexo</option>
                    <option value="celula_leader">Líder de Célula en Hogar</option>
                    <option value="sede_leader">Encargado de Sede</option>
                    <option value="church_pastor_admin">Pastor Principal (Admin General)</option>
                  </select>
                </div>

                <div>
                  <label className="block font-semibold mb-1">Ámbito / Sede Asignada</label>
                  <input
                    type="text"
                    value={editingAssignment.scopeName || ''}
                    onChange={(e) =>
                      setEditingAssignment({ ...editingAssignment, scopeName: e.target.value })
                    }
                    placeholder="Templo Central / Anexo San Pedro"
                    className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                  />
                </div>
              </div>

              <div>
                <label className="block font-semibold mb-1">Notas y Responsabilidades</label>
                <textarea
                  rows={2}
                  value={editingAssignment.notes || ''}
                  onChange={(e) =>
                    setEditingAssignment({ ...editingAssignment, notes: e.target.value })
                  }
                  placeholder="Descripción de tareas ministeriales asignadas..."
                  className="w-full p-2.5 rounded-xl border bg-slate-50 dark:bg-[#1A1C24] border-slate-200 dark:border-white/10"
                />
              </div>

              <div className="pt-3 border-t border-slate-200 dark:border-white/10 flex items-center justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setIsModalOpen(false)}
                  className="px-4 py-2 rounded-xl border text-xs font-semibold cursor-pointer"
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 rounded-xl bg-[#F47B20] text-white font-bold text-xs shadow-md hover:bg-[#FF882E] cursor-pointer flex items-center gap-1.5"
                >
                  <Save className="w-3.5 h-3.5" />
                  <span>Confirmar Asignación</span>
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
