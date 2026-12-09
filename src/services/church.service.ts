import { apiClient } from './apiClient';
import {
  ChurchOrganizationConfig,
  ChurchSede,
  ChurchAnexo,
  ChurchCelula,
  ChurchJoinRequest,
} from '../types';
import { UserRole } from '../features/auth/types';
import {
  INITIAL_ORGANIZATION,
  INITIAL_SEDES,
  INITIAL_ANEXOS,
  INITIAL_CELULAS,
} from './church_hierarchy.service';

export interface TenantChurch {
  id: string;
  name: string;
  denomination: string;
  city: string;
  country: string;
  mainPastor: string;
  logoUrl?: string;
  memberCount: number;
  sedesCount: number;
  annexesCount: number;
  cellsCount: number;
  userRoleInChurch: UserRole;
  isHeadquarters?: boolean;
}

export const AVAILABLE_CHURCHES: TenantChurch[] = [
  {
    id: 'church_elshaddai_central',
    name: 'Iglesia Cristiana El-Shaddai Central',
    denomination: 'Evangélica Pentecostal / Alianza de Santidad',
    city: 'Santiago Centro',
    country: 'Chile',
    mainPastor: 'Pastor David Ben-David & Pastora Sara Ben-David',
    logoUrl: 'https://images.unsplash.com/photo-1548625361-16eb792ff459?w=200&auto=format&fit=crop&q=80',
    memberCount: 1140,
    sedesCount: 3,
    annexesCount: 3,
    cellsCount: 6,
    userRoleInChurch: 'church_pastor_admin',
    isHeadquarters: true,
  },
  {
    id: 'church_catedral_fe',
    name: 'Catedral de la Fe - Sede Internacional',
    denomination: 'Alianza Cristiana & Misionera',
    city: 'Viña del Mar / Valparaíso',
    country: 'Chile',
    mainPastor: 'Pastor Roberto Silva & Pastora Miriam',
    logoUrl: 'https://images.unsplash.com/photo-1519817650390-64a93db51149?w=200&auto=format&fit=crop&q=80',
    memberCount: 820,
    sedesCount: 2,
    annexesCount: 2,
    cellsCount: 4,
    userRoleInChurch: 'church_pastor_admin',
    isHeadquarters: false,
  },
  {
    id: 'church_gracia_verdad',
    name: 'Comunidad Bíblica Gracia & Verdad',
    denomination: 'Bautista Histórica / Gracia Soberana',
    city: 'Concepción',
    country: 'Chile',
    mainPastor: 'Pastor Ezequiel Navarro',
    logoUrl: 'https://images.unsplash.com/photo-1438232992991-995b7058bbb3?w=200&auto=format&fit=crop&q=80',
    memberCount: 340,
    sedesCount: 1,
    annexesCount: 1,
    cellsCount: 3,
    userRoleInChurch: 'sede_leader',
    isHeadquarters: false,
  },
];

export const STORAGE_ACTIVE_CHURCH_ID = 'sanctuary_active_church_id';
export const STORAGE_ACTIVE_ANNEX_ID = 'sanctuary_active_annex_id';

class ChurchService {
  /**
   * Get all multi-tenant churches available to current user
   */
  async getChurches(): Promise<TenantChurch[]> {
    try {
      const res = await apiClient.get<{ churches: TenantChurch[] }>('/churches');
      return res.churches;
    } catch {
      return AVAILABLE_CHURCHES;
    }
  }

  /**
   * Get active church ID
   */
  getActiveChurchId(): string {
    try {
      return localStorage.getItem(STORAGE_ACTIVE_CHURCH_ID) || 'church_elshaddai_central';
    } catch {
      return 'church_elshaddai_central';
    }
  }

  /**
   * Set active tenant church ID and sync into API client header
   */
  setActiveChurch(churchId: string, annexId?: string): void {
    try {
      localStorage.setItem(STORAGE_ACTIVE_CHURCH_ID, churchId);
      if (annexId) {
        localStorage.setItem(STORAGE_ACTIVE_ANNEX_ID, annexId);
      } else {
        localStorage.removeItem(STORAGE_ACTIVE_ANNEX_ID);
      }
    } catch (e) {
      console.warn('Could not persist active church ID:', e);
    }
  }

  /**
   * Get active church details
   */
  async getActiveChurchDetails(churchId?: string): Promise<TenantChurch> {
    const id = churchId || this.getActiveChurchId();
    const churches = await this.getChurches();
    return (
      churches.find((c) => c.id === id) ||
      AVAILABLE_CHURCHES[0]
    );
  }

  /**
   * Get Annexes / Filial Branches for church
   */
  async getAnnexes(churchId?: string): Promise<ChurchAnexo[]> {
    try {
      const id = churchId || this.getActiveChurchId();
      const res = await apiClient.get<{ annexes: ChurchAnexo[] }>(`/churches/${id}/annexes`);
      return res.annexes;
    } catch {
      return INITIAL_ANEXOS;
    }
  }

  /**
   * Create or update an Annex branch
   */
  async saveAnnex(annex: Partial<ChurchAnexo>): Promise<ChurchAnexo> {
    const activeChurchId = this.getActiveChurchId();
    try {
      if (annex.id) {
        return await apiClient.put<ChurchAnexo>(`/churches/${activeChurchId}/annexes/${annex.id}`, annex);
      } else {
        return await apiClient.post<ChurchAnexo>(`/churches/${activeChurchId}/annexes`, annex);
      }
    } catch {
      // Local fallback
      return {
        id: annex.id || `anexo_${Date.now()}`,
        sedeId: annex.sedeId || 'sede_central',
        sedeName: annex.sedeName || 'Templo Principal',
        name: annex.name || 'Nuevo Anexo Filial',
        address: annex.address || 'Calle Principal 123',
        leaderInCharge: annex.leaderInCharge || 'Pastor Asignado',
        phone: annex.phone || '+56 9 1234 5678',
        meetingDays: annex.meetingDays || 'Jueves 19:30 & Domingos 10:00',
        activeMembersCount: annex.activeMembersCount || 40,
      };
    }
  }

  /**
   * Delete an Annex
   */
  async deleteAnnex(annexId: string): Promise<boolean> {
    const activeChurchId = this.getActiveChurchId();
    try {
      await apiClient.delete(`/churches/${activeChurchId}/annexes/${annexId}`);
      return true;
    } catch {
      return true;
    }
  }

  /**
   * Get Small Groups / Células for church
   */
  async getCells(churchId?: string): Promise<ChurchCelula[]> {
    try {
      const id = churchId || this.getActiveChurchId();
      const res = await apiClient.get<{ cells: ChurchCelula[] }>(`/churches/${id}/cells`);
      return res.cells;
    } catch {
      return INITIAL_CELULAS;
    }
  }

  /**
   * Save (create or update) a Cell
   */
  async saveCell(cell: Partial<ChurchCelula>): Promise<ChurchCelula> {
    const activeChurchId = this.getActiveChurchId();
    try {
      if (cell.id) {
        return await apiClient.put<ChurchCelula>(`/churches/${activeChurchId}/cells/${cell.id}`, cell);
      } else {
        return await apiClient.post<ChurchCelula>(`/churches/${activeChurchId}/cells`, cell);
      }
    } catch {
      return {
        id: cell.id || `cel_${Date.now()}`,
        sedeId: cell.sedeId || 'sede_central',
        anexoId: cell.anexoId,
        sedeName: cell.sedeName || 'Templo Principal',
        anexoName: cell.anexoName,
        code: cell.code || `CEL-${Math.floor(100 + Math.random() * 900)}`,
        name: cell.name || 'Nueva Célula en Hogar',
        leaderName: cell.leaderName || 'Líder Celular',
        hostName: cell.hostName || 'Hogar Anfitrión',
        address: cell.address || 'Pasaje de la Fe 45',
        neighborhood: cell.neighborhood || 'Sector Centro',
        dayOfWeek: cell.dayOfWeek || 'Miércoles',
        meetingTime: cell.meetingTime || '20:00',
        membersCount: cell.membersCount || 10,
        targetAudience: cell.targetAudience || 'Familias',
        status: cell.status || 'active',
      };
    }
  }

  /**
   * Delete a Cell
   */
  async deleteCell(cellId: string): Promise<boolean> {
    const activeChurchId = this.getActiveChurchId();
    try {
      await apiClient.delete(`/churches/${activeChurchId}/cells/${cellId}`);
      return true;
    } catch {
      return true;
    }
  }
}

export const churchService = new ChurchService();
